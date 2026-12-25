# Claude Code State Audit & Cleanup Scripts (PowerShell)

This document contains two PowerShell options for auditing, backing up, and cleaning up leftover Claude Code state files on Windows while preserving `settings.json` and `settings.local.json`:

1. **Fast Standalone Scripts (Phase 1 & Phase 2):** Prunes heavy dependency trees (`node_modules`, `.git`, etc.) for rapid execution.
2. **Hardened Advanced Function (`Invoke-ClaudeCodeCleanup`):** Uses `[CmdletBinding(SupportsShouldProcess)]`, `-Verbose` logging, and defensive controls assuming a hostile environment (blocks symlinks/junctions, enforces path boundary checks, uses `-LiteralPath`, and strips restrictive file attributes).

---

## Option 1: Fast Standalone Scripts

### Phase 1: Fast Read-Only Audit Script

```powershell
# Phase 1: Fast Read-Only Claude Code State Audit
$ErrorActionPreference = "SilentlyContinue"

$UserProfile = "C:\Users\jlbal"
$UserClaudeDir = "$UserProfile\.claude"
$UserClaudeJson = "$UserProfile\.claude.json"
$CodeRoot = "C:\__Code"
$ExcludeFiles = @("settings.json", "settings.local.json")

# Heavy folders to skip completely during traversal
$SkipDirs = @("node_modules", ".git", ".venv", "venv", "env", "__pycache__", "bin", "obj", "target", "dist", "build", ".next", ".nuxt", "vendor", "packages")

$TargetFiles = [System.Collections.Generic.List[System.IO.FileInfo]]::new()

# 1. Check C:\Users\jlbal\.claude
if (Test-Path $UserClaudeDir) {
    Get-ChildItem -Path $UserClaudeDir -Recurse -File -Force | Where-Object {
        $_.Name -notin $ExcludeFiles
    } | ForEach-Object { $TargetFiles.Add($_) }
}

# 2. Check C:\Users\jlbal\.claude.json
if (Test-Path $UserClaudeJson) {
    $TargetFiles.Add((Get-Item -Path $UserClaudeJson -Force))
}

# 3. Fast pruned search of C:\__Code
function Search-CodeFast {
    param([string]$CurrentPath)
    
    # Check files in current directory
    foreach ($File in (Get-ChildItem -Path $CurrentPath -File -Force)) {
        if ($File.Name -in @(".mcp.json", "CLAUDE.md")) {
            $TargetFiles.Add($File)
        }
    }

    # Check subdirectories
    foreach ($Dir in (Get-ChildItem -Path $CurrentPath -Directory -Force)) {
        if ($Dir.Name -in $SkipDirs) { continue }
        
        if ($Dir.Name -eq ".claude") {
            # Grab everything inside .claude except settings files
            Get-ChildItem -Path $Dir.FullName -Recurse -File -Force | Where-Object {
                $_.Name -notin $ExcludeFiles
            } | ForEach-Object { $TargetFiles.Add($_) }
        } else {
            Search-CodeFast -CurrentPath $Dir.FullName
        }
    }
}

if (Test-Path $CodeRoot) {
    Write-Host "Scanning $CodeRoot (skipping node_modules, .git, etc.)..." -ForegroundColor Gray
    Search-CodeFast -CurrentPath $CodeRoot
}

Write-Host "`n=== SUMMARY BY FOLDER ===" -ForegroundColor Cyan
$TargetFiles | Group-Object DirectoryName | Select-Object `
    @{Name="Folder"; Expression={$_.Name}},
    @{Name="FileCount"; Expression={$_.Count}},
    @{Name="TotalSize_KB"; Expression={[math]::Round(($_.Group | Measure-Object Length -Sum).Sum / 1KB, 2)}} |
    Format-Table -AutoSize

Write-Host "`n=== NON-CACHE FILES (FULL LIST) ===" -ForegroundColor Cyan
$TargetFiles | Where-Object { $_.FullName -notmatch "\\cache\\|\\logs\\" } | Select-Object `
    FullName,
    @{Name="Size_KB"; Expression={[math]::Round($_.Length / 1KB, 2)}},
    LastWriteTime |
    Format-Table -AutoSize
```

### Phase 2: Fast Backup & Cleanup Script (`-DryRun $true` by default)

```powershell
# Phase 2: Fast Claude Code Backup & Cleanup Script
param (
    [bool]$DryRun = $true
)

$ErrorActionPreference = "Stop"

$UserProfile = "C:\Users\jlbal"
$UserClaudeDir = "$UserProfile\.claude"
$UserClaudeJson = "$UserProfile\.claude.json"
$CodeRoot = "C:\__Code"
$ExcludeFiles = @("settings.json", "settings.local.json")
$SkipDirs = @("node_modules", ".git", ".venv", "venv", "env", "__pycache__", "bin", "obj", "target", "dist", "build", ".next", ".nuxt", "vendor", "packages")

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupRoot = "$env:USERPROFILE\Desktop\ClaudeBackup_$Timestamp"

$TargetFiles = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
$TargetDirs  = [System.Collections.Generic.List[System.IO.DirectoryInfo]]::new()

# 1. Gather C:\Users\jlbal\.claude
if (Test-Path $UserClaudeDir) {
    Get-ChildItem -Path $UserClaudeDir -Recurse -File -Force | Where-Object {
        $_.Name -notin $ExcludeFiles
    } | ForEach-Object { $TargetFiles.Add($_) }

    Get-ChildItem -Path $UserClaudeDir -Recurse -Directory -Force | ForEach-Object {
        $TargetDirs.Add($_)
    }
}

# 2. Gather C:\Users\jlbal\.claude.json
if (Test-Path $UserClaudeJson) {
    $TargetFiles.Add((Get-Item -Path $UserClaudeJson -Force))
}

# 3. Fast pruned gather of C:\__Code
function Gather-CodeFast {
    param([string]$CurrentPath)
    
    foreach ($File in (Get-ChildItem -Path $CurrentPath -File -Force -ErrorAction SilentlyContinue)) {
        if ($File.Name -in @(".mcp.json", "CLAUDE.md")) {
            $TargetFiles.Add($File)
        }
    }

    foreach ($Dir in (Get-ChildItem -Path $CurrentPath -Directory -Force -ErrorAction SilentlyContinue)) {
        if ($Dir.Name -in $SkipDirs) { continue }
        
        if ($Dir.Name -eq ".claude") {
            $TargetDirs.Add($Dir)
            Get-ChildItem -Path $Dir.FullName -Recurse -Directory -Force | ForEach-Object { $TargetDirs.Add($_) }
            Get-ChildItem -Path $Dir.FullName -Recurse -File -Force | Where-Object {
                $_.Name -notin $ExcludeFiles
            } | ForEach-Object { $TargetFiles.Add($_) }
        } else {
            Gather-CodeFast -CurrentPath $Dir.FullName
        }
    }
}

if (Test-Path $CodeRoot) {
    Gather-CodeFast -CurrentPath $CodeRoot
}

if ($DryRun) {
    Write-Host "[DRY RUN MODE] No files will be copied or deleted." -ForegroundColor Yellow
    Write-Host "Backup destination would be: $BackupRoot`n" -ForegroundColor Yellow
} else {
    Write-Host "[LIVE RUN] Backing up to: $BackupRoot`n" -ForegroundColor Red
}

# Backup and Delete Files
foreach ($File in $TargetFiles) {
    $RelativePath = $File.FullName -replace "^([A-Za-z]):\\", '$1\'
    $DestPath = Join-Path -Path $BackupRoot -ChildPath $RelativePath

    if ($DryRun) {
        Write-Host "[DRY RUN] Would backup & delete file: $($File.FullName)"
    } else {
        $DestDir = Split-Path -Path $DestPath -Parent
        if (-not (Test-Path $DestDir)) {
            New-Item -ItemType Directory -Path $DestDir -Force | Out-Null
        }
        Copy-Item -Path $File.FullName -Destination $DestPath -Force
        Remove-Item -Path $File.FullName -Force
        Write-Host "[DELETED] $($File.FullName)" -ForegroundColor Green
    }
}

# Clean Up Empty Folders Bottom-Up
$SortedDirs = $TargetDirs | Sort-Object { $_.FullName.Length } -Descending | Select-Object -Unique

foreach ($Dir in $SortedDirs) {
    if ($DryRun) {
        $RemainingItems = Get-ChildItem -Path $Dir.FullName -Force | Where-Object {
            $_.FullName -notin $TargetFiles.FullName -and $_.FullName -notin $TargetDirs.FullName
        }
        if ($RemainingItems.Count -eq 0) {
            Write-Host "[DRY RUN] Would remove empty folder: $($Dir.FullName)"
        }
    } else {
        if (Test-Path $Dir.FullName) {
            $ItemsLeft = Get-ChildItem -Path $Dir.FullName -Force
            if ($ItemsLeft.Count -eq 0) {
                Remove-Item -Path $Dir.FullName -Force
                Write-Host "[REMOVED FOLDER] $($Dir.FullName)" -ForegroundColor DarkGray
            }
        }
    }
}

if ($DryRun) {
    Write-Host "`nDry run complete. To execute for real, run: .\CleanupClaude.ps1 -DryRun `$false" -ForegroundColor Yellow
} else {
    Write-Host "`nCleanup complete! Backup saved at: $BackupRoot" -ForegroundColor Cyan
}
```

---

## Option 2: Hardened Advanced Function (`Invoke-ClaudeCodeCleanup`)

This version treats Claude Code state artifacts as potentially hostile:
- **Blocks Symlinks/Junctions:** Refuses to traverse or delete `ReparsePoint` objects to prevent directory escape attacks.
- **Boundary Enforcement:** Asserts every file/folder path resides strictly inside `C:\Users\jlbal\.claude`, `C:\Users\jlbal\.claude.json`, or `C:\__Code\`.
- **Literal Paths Only:** Uses `-LiteralPath` throughout so wildcard characters (`[`, `]`, `*`) in filenames cannot expand unexpectedly.
- **Attribute Normalization:** Clears `ReadOnly`, `Hidden`, and `System` attributes before deletion.
- **Full CmdletBinding:** Supports `-AuditOnly`, `-DryRun` (default `$true`), `-Verbose`, `-WhatIf`, and `-Confirm`.

```powershell
function Invoke-ClaudeCodeCleanup {
    <#
    .SYNOPSIS
        Hardened audit, backup, and cleanup tool for Claude Code state artifacts.
    .DESCRIPTION
        Scans for Claude Code state files while treating the target environment as hostile:
        - Blocks symlink/junction/reparse-point traversal to prevent escape attacks.
        - Uses -LiteralPath exclusively to neutralize wildcard filename injection.
        - Enforces strict root-boundary assertions before any read/copy/delete operation.
        - Prunes heavy dependency trees for rapid execution.
    .EXAMPLE
        Invoke-ClaudeCodeCleanup -AuditOnly -Verbose
    .EXAMPLE
        Invoke-ClaudeCodeCleanup -DryRun $true -Verbose
    .EXAMPLE
        Invoke-ClaudeCodeCleanup -DryRun $false -Confirm:$false -Verbose
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$UserProfilePath = 'C:\Users\jlbal',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$CodeRootPath = 'C:\__Code',

        [Parameter()]
        [switch]$AuditOnly,

        [Parameter()]
        [bool]$DryRun = $true
    )

    begin {
        $ErrorActionPreference = 'Stop'

        # Normalize and validate base paths
        $ResolvedUserProfile = [System.IO.Path]::GetFullPath($UserProfilePath).TrimEnd('\')
        $UserClaudeDir       = Join-Path -Path $ResolvedUserProfile -ChildPath '.claude'
        $UserClaudeJson      = Join-Path -Path $ResolvedUserProfile -ChildPath '.claude.json'
        $ResolvedCodeRoot    = [System.IO.Path]::GetFullPath($CodeRootPath).TrimEnd('\')

        $ExcludeFiles = @('settings.json', 'settings.local.json')
        $SkipDirs     = @(
            'node_modules', '.git', '.venv', 'venv', 'env', '__pycache__',
            'bin', 'obj', 'target', 'dist', 'build', '.next', '.nuxt',
            'vendor', 'packages', '.terraform', '.gradle', '.cargo'
        )

        $Timestamp  = Get-Date -Format 'yyyyMMdd_HHmmss'
        $BackupRoot = Join-Path -Path $env:USERPROFILE -ChildPath "Desktop\ClaudeBackup_$Timestamp"

        $TargetFiles = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
        $TargetDirs  = [System.Collections.Generic.List[System.IO.DirectoryInfo]]::new()
        $SeenPaths   = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

        # Helper: Detect Symlinks, Junctions, and Mount Points
        function Test-IsReparsePoint {
            param([System.IO.FileSystemInfo]$Item)
            return (($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
        }

        # Helper: Enforce strict boundary containment
        function Assert-WithinAllowedBoundary {
            param([string]$FullPath)
            $Normalized = [System.IO.Path]::GetFullPath($FullPath)
            $InUserClaude = $Normalized.StartsWith("$UserClaudeDir\", [System.StringComparison]::OrdinalIgnoreCase) -or
                            $Normalized.Equals($UserClaudeDir, [System.StringComparison]::OrdinalIgnoreCase)
            $IsUserJson   = $Normalized.Equals($UserClaudeJson, [System.StringComparison]::OrdinalIgnoreCase)
            $InCodeRoot   = $Normalized.StartsWith("$ResolvedCodeRoot\", [System.StringComparison]::OrdinalIgnoreCase)

            if (-not ($InUserClaude -or $IsUserJson -or $InCodeRoot)) {
                throw "SECURITY VIOLATION: Path '$Normalized' escaped allowed audit boundaries. Aborting immediately."
            }
        }

        # Helper: Safe non-reparse recursive collector for a .claude directory
        function Collect-ClaudeDirectorySafe {
            param([System.IO.DirectoryInfo]$ClaudeDir)

            if (Test-IsReparsePoint -Item $ClaudeDir) {
                Write-Warning "HOSTILE INDICATOR: Skipping reparse point/junction at '$($ClaudeDir.FullName)'"
                return
            }

            Assert-WithinAllowedBoundary -FullPath $ClaudeDir.FullName
            if ($SeenPaths.Add($ClaudeDir.FullName)) {
                $TargetDirs.Add($ClaudeDir)
            }

            $Queue = [System.Collections.Generic.Queue[System.IO.DirectoryInfo]]::new()
            $Queue.Enqueue($ClaudeDir)

            while ($Queue.Count -gt 0) {
                $CurrentDir = $Queue.Dequeue()
                Write-Verbose "Inspecting .claude internal folder: $($CurrentDir.FullName)"

                try {
                    $Entries = $CurrentDir.GetFileSystemInfos()
                } catch {
                    Write-Warning "Access denied or error reading '$($CurrentDir.FullName)': $_"
                    continue
                }

                foreach ($Entry in $Entries) {
                    Assert-WithinAllowedBoundary -FullPath $Entry.FullName

                    if (Test-IsReparsePoint -Item $Entry) {
                        Write-Warning "HOSTILE INDICATOR: Blocked reparse point inside .claude tree: '$($Entry.FullName)'"
                        continue
                    }

                    if ($Entry -is [System.IO.DirectoryInfo]) {
                        if ($SeenPaths.Add($Entry.FullName)) {
                            $TargetDirs.Add($Entry)
                        }
                        $Queue.Enqueue($Entry)
                    } elseif ($Entry -is [System.IO.FileInfo]) {
                        if ($Entry.Name -notin $ExcludeFiles) {
                            if ($SeenPaths.Add($Entry.FullName)) {
                                $TargetFiles.Add($Entry)
                            }
                        } else {
                            Write-Verbose "Preserving excluded settings file: $($Entry.FullName)"
                        }
                    }
                }
            }
        }

        # Helper: Fast iterative scanner for C:\__Code (avoids stack overflow & reparse traps)
        function Search-CodeTreeSafe {
            param([string]$RootPath)

            $RootInfo = [System.IO.DirectoryInfo]::new($RootPath)
            if (Test-IsReparsePoint -Item $RootInfo) {
                throw "SECURITY VIOLATION: Code root '$RootPath' is a reparse point."
            }

            $Queue = [System.Collections.Generic.Queue[System.IO.DirectoryInfo]]::new()
            $Queue.Enqueue($RootInfo)

            while ($Queue.Count -gt 0) {
                $Current = $Queue.Dequeue()
                Write-Verbose "Scanning directory: $($Current.FullName)"

                try {
                    $Children = $Current.GetFileSystemInfos()
                } catch {
                    Write-Warning "Unable to enumerate '$($Current.FullName)': $_"
                    continue
                }

                foreach ($Child in $Children) {
                    if (Test-IsReparsePoint -Item $Child) {
                        Write-Warning "HOSTILE INDICATOR: Ignoring symlink/junction at '$($Child.FullName)'"
                        continue
                    }

                    if ($Child -is [System.IO.DirectoryInfo]) {
                        if ($Child.Name -in $SkipDirs) {
                            Write-Verbose "Skipping heavy dependency folder: $($Child.FullName)"
                            continue
                        }

                        if ($Child.Name -eq '.claude') {
                            Write-Verbose "Found .claude state directory: $($Child.FullName)"
                            Collect-ClaudeDirectorySafe -ClaudeDir $Child
                        } else {
                            $Queue.Enqueue($Child)
                        }
                    } elseif ($Child -is [System.IO.FileInfo]) {
                        if ($Child.Name -in @('.mcp.json', 'CLAUDE.md')) {
                            Assert-WithinAllowedBoundary -FullPath $Child.FullName
                            if ($SeenPaths.Add($Child.FullName)) {
                                Write-Verbose "Found standalone Claude config/instruction file: $($Child.FullName)"
                                $TargetFiles.Add($Child)
                            }
                        }
                    }
                }
            }
        }
    }

    process {
        Write-Verbose "Starting hardened Claude Code audit..."
        Write-Verbose "Target User Profile: $ResolvedUserProfile"
        Write-Verbose "Target Code Root:    $ResolvedCodeRoot"

        # 1. Inspect C:\Users\jlbal\.claude
        if (Test-Path -LiteralPath $UserClaudeDir) {
            Write-Verbose "Scanning global Claude directory: $UserClaudeDir"
            $GlobalDirInfo = [System.IO.DirectoryInfo]::new($UserClaudeDir)
            Collect-ClaudeDirectorySafe -ClaudeDir $GlobalDirInfo
        } else {
            Write-Verbose "Global Claude directory not found at $UserClaudeDir"
        }

        # 2. Inspect C:\Users\jlbal\.claude.json
        if (Test-Path -LiteralPath $UserClaudeJson) {
            $JsonInfo = [System.IO.FileInfo]::new($UserClaudeJson)
            if (Test-IsReparsePoint -Item $JsonInfo) {
                Write-Warning "HOSTILE INDICATOR: '$UserClaudeJson' is a symlink/reparse point. Skipping."
            } else {
                Assert-WithinAllowedBoundary -FullPath $JsonInfo.FullName
                if ($SeenPaths.Add($JsonInfo.FullName)) {
                    Write-Verbose "Found global state file: $UserClaudeJson"
                    $TargetFiles.Add($JsonInfo)
                }
            }
        }

        # 3. Inspect C:\__Code
        if (Test-Path -LiteralPath $ResolvedCodeRoot) {
            Write-Verbose "Starting pruned traversal of $ResolvedCodeRoot..."
            Search-CodeTreeSafe -RootPath $ResolvedCodeRoot
        } else {
            Write-Warning "Code root '$ResolvedCodeRoot' does not exist."
        }

        # Output Phase 1 Audit Summary
        Write-Host "`n=== AUDIT SUMMARY BY FOLDER ===" -ForegroundColor Cyan
        if ($TargetFiles.Count -eq 0) {
            Write-Host "No targeted Claude Code state files found." -ForegroundColor Green
            return
        }

        $TargetFiles | Group-Object DirectoryName | Select-Object `
            @{Name = 'Folder'; Expression = { $_.Name } },
            @{Name = 'FileCount'; Expression = { $_.Count } },
            @{Name = 'TotalSize_KB'; Expression = { [math]::Round(($_.Group | Measure-Object Length -Sum).Sum / 1KB, 2) } } |
            Format-Table -AutoSize

        Write-Host "`n=== NON-CACHE / NON-LOG FILES ===" -ForegroundColor Cyan
        $TargetFiles | Where-Object { $_.FullName -notmatch '\\cache\\|\\logs\\' } | Select-Object `
            FullName,
            @{Name = 'Size_KB'; Expression = { [math]::Round($_.Length / 1KB, 2) } },
            LastWriteTime |
            Format-Table -AutoSize

        if ($AuditOnly) {
            Write-Verbose "AuditOnly switch specified. Exiting before backup/cleanup phase."
            return
        }

        # Phase 2: Backup & Cleanup
        if ($DryRun) {
            Write-Host "[DRY RUN MODE] Simulation only. Backup path would be: $BackupRoot`n" -ForegroundColor Yellow
        } else {
            Write-Host "[LIVE EXECUTION] Backing up to: $BackupRoot`n" -ForegroundColor Red
        }

        foreach ($File in $TargetFiles) {
            Assert-WithinAllowedBoundary -FullPath $File.FullName

            $RelativePath = $File.FullName -replace '^([A-Za-z]):\\', '$1\'
            $DestPath     = Join-Path -Path $BackupRoot -ChildPath $RelativePath

            if ($DryRun) {
                Write-Verbose "[DRY RUN] Would backup '$($File.FullName)' -> '$DestPath' and delete source."
            } else {
                if ($PSCmdlet.ShouldProcess($File.FullName, "Backup to '$DestPath' and Delete")) {
                    $DestDir = Split-Path -Path $DestPath -Parent
                    if (-not (Test-Path -LiteralPath $DestDir)) {
                        New-Item -ItemType Directory -Path $DestDir -Force | Out-Null
                    }

                    Write-Verbose "Copying '$($File.FullName)' to '$DestPath'"
                    Copy-Item -LiteralPath $File.FullName -Destination $DestPath -Force

                    # Strip ReadOnly/Hidden/System attributes in case hostile process locked the file
                    if ($File.Attributes -ne [System.IO.FileAttributes]::Normal) {
                        Write-Verbose "Normalizing attributes on '$($File.FullName)'"
                        $File.Attributes = [System.IO.FileAttributes]::Normal
                    }

                    Write-Verbose "Deleting '$($File.FullName)'"
                    Remove-Item -LiteralPath $File.FullName -Force
                }
            }
        }

        # Bottom-Up Directory Cleanup
        $SortedDirs = $TargetDirs | Sort-Object { $_.FullName.Length } -Descending

        foreach ($Dir in $SortedDirs) {
            Assert-WithinAllowedBoundary -FullPath $Dir.FullName

            if ($DryRun) {
                $Remaining = $Dir.GetFileSystemInfos() | Where-Object {
                    -not $SeenPaths.Contains($_.FullName)
                }
                if ($Remaining.Count -eq 0) {
                    Write-Verbose "[DRY RUN] Would remove empty directory: $($Dir.FullName)"
                } else {
                    Write-Verbose "[DRY RUN] Preserving directory (contains excluded settings): $($Dir.FullName)"
                }
            } else {
                if (Test-Path -LiteralPath $Dir.FullName) {
                    $DirInfo = [System.IO.DirectoryInfo]::new($Dir.FullName)
                    if (Test-IsReparsePoint -Item $DirInfo) {
                        Write-Warning "HOSTILE INDICATOR: Refusing to delete reparse point directory '$($Dir.FullName)'"
                        continue
                    }

                    if ($DirInfo.GetFileSystemInfos().Count -eq 0) {
                        if ($PSCmdlet.ShouldProcess($Dir.FullName, 'Remove empty directory')) {
                            if ($DirInfo.Attributes -ne [System.IO.FileAttributes]::Directory) {
                                $DirInfo.Attributes = [System.IO.FileAttributes]::Directory
                            }
                            Write-Verbose "Removing empty directory: $($Dir.FullName)"
                            Remove-Item -LiteralPath $Dir.FullName -Force
                        }
                    } else {
                        Write-Verbose "Directory not empty (settings preserved), skipping removal: $($Dir.FullName)"
                    }
                }
            }
        }
    }

    end {
        if (-not $AuditOnly) {
            if ($DryRun) {
                Write-Host "`n[DRY RUN COMPLETE] Run with '-DryRun `$false -Confirm:`$false -Verbose' to execute." -ForegroundColor Yellow
            } else {
                Write-Host "`n[CLEANUP COMPLETE] Backup saved at: $BackupRoot" -ForegroundColor Cyan
            }
        }
    }
}
```

---

### Quick Usage Reference

```powershell
# 1. Dot-source the function into your PowerShell session
. .\Invoke-ClaudeCodeCleanup.ps1

# 2. Run Read-Only Audit with verbose progress
Invoke-ClaudeCodeCleanup -AuditOnly -Verbose

# 3. Preview backup & deletion in Dry-Run mode
Invoke-ClaudeCodeCleanup -Verbose

# 4. Execute live backup & cleanup
Invoke-ClaudeCodeCleanup -DryRun $false -Confirm:$false -Verbose
```
