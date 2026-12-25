param(
 $Name = "Grok", $Email = "grok@veritas-vindex.local", $Passphrase = ""  # leave empty for no passphrase; set one if you want
)

# Check gpg exists
if (-not (Get-Command gpg -ErrorAction SilentlyContinue)) {
    throw "gpg not found. Install Gpg4win or gnupg via winget."
}

$batch = @"
%no-protection
Key-Type: RSA
Key-Length: 4096
Name-Real: $Name
Name-Email: $Email
Expire-Date: 2y
%commit
"@

$batch | Out-File -Encoding ascii "$env:TEMP\grok-key-batch.txt"
gpg --batch --generate-key "$env:TEMP\grok-key-batch.txt"
Remove-Item "$env:TEMP\grok-key-batch.txt"

# Grab the new key ID
$kid = (gpg --list-secret-keys --keyid-format LONG $Email |
    Select-String "sec\s+rsa4096/" |
    ForEach-Object { $_.Line -split '/' }[1].Trim().Split(' ')[0])

Write-Host "Key ID: $kid"
Write-Host "Exporting public key to grok-public.asc..."
gpg --armor --export $kid | Out-File -Encoding ascii grok-public.asc

# Configure git locally for this repo
git config user.signingkey $kid
git config commit.gpgsign true
git config gpg.format openpgps
Write-Host "Git signing configured. Public key saved to grok-public.asc — upload that to GitHub Settings > SSH and GPG keys."