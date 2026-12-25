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
        Invoke-ClaudeCodeCleanup -DryRun $false -Verbose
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
@{Name = 'Folder'; Expression = { $.Name } },
@{Name = 'FileCount'; Expression = { $.Count } },
@{Name = 'TotalSize_KB'; Expression = { [math]::Round(($_.Group | Measure-Object Length -Sum).Sum / 1KB, 2) } } |
Format-Table -AutoSize
Write-Host "n=== NON-CACHE / NON-LOG FILES ===" -ForegroundColor Cyan $TargetFiles | Where-Object { $_.FullName -notmatch '\\cache\\|\\logs\\' } | Select-Object 
FullName,
@{Name = 'Size_KB'; Expression = { [math]::Round($_.Length / 1KB, 2) } },
LastWriteTime |
Format-Table -AutoSize
if ($AuditOnly) {
Write-Verbose "AuditOnly switch specified. Exiting before backup/cleanup phase."
return
}