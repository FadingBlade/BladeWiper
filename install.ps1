# BladeWiper Windows Installer
# Run with: irm https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/install.ps1 | iex

$ErrorActionPreference = "Stop"
$REPO = "https://raw.githubusercontent.com/FadingBlade/BladeWiper/main"

function Write-Step { Write-Host "  $args" -ForegroundColor Cyan }
function Write-Ok { Write-Host "  [OK] $args" -ForegroundColor Green }
function Write-Warn { Write-Host "  [!] $args" -ForegroundColor Yellow }
function Write-Fail { Write-Host "  [X] $args" -ForegroundColor Red; exit 1 }

Write-Host ""
Write-Host "  BladeWiper installer" -ForegroundColor Cyan
Write-Host " - GitHub history & contributor wiper" -ForegroundColor DarkGray
Write-Host ""

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Step "Installing Git..."
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements
    } else {
        Write-Fail "winget is required to install Git automatically."
    }
    $env:PATH = [Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [Environment]::GetEnvironmentVariable("PATH", "User")
}
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Write-Fail "Git is still not available. Open a new terminal and re-run." }
Write-Ok "Git ready"

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Step "Installing GitHub CLI..."
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id GitHub.cli -e --accept-package-agreements --accept-source-agreements
    } else {
        Write-Fail "winget is required to install GitHub CLI automatically."
    }
    $env:PATH = [Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [Environment]::GetEnvironmentVariable("PATH", "User")
}
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Write-Fail "GitHub CLI is still not available. Open a new terminal and re-run." }
Write-Ok "GitHub CLI ready"

gh auth status 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Warn "GitHub CLI is not authenticated."
    Write-Step "Starting GitHub authentication..."
    gh auth login
}
gh auth status 2>$null
if ($LASTEXITCODE -ne 0) { Write-Fail "GitHub authentication is required." }
Write-Ok "GitHub CLI authenticated"

$gitName = git config --get user.name
$gitEmail = git config --get user.email
if ([string]::IsNullOrWhiteSpace($gitName)) {
    $gitName = Read-Host "  Git user name"
    if ([string]::IsNullOrWhiteSpace($gitName)) { Write-Fail "Git user name is required." }
    git config --global user.name "$gitName"
}
if ([string]::IsNullOrWhiteSpace($gitEmail)) {
    $gitEmail = Read-Host "  Git user email"
    if ([string]::IsNullOrWhiteSpace($gitEmail)) { Write-Fail "Git user email is required." }
    git config --global user.email "$gitEmail"
}
Write-Ok "Git identity configured"

$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\gh-wipe"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Write-Step "Installing to: $InstallDir"

$DestPs1 = Join-Path $InstallDir "gh-wipe.ps1"
Invoke-WebRequest -Uri "$REPO/bin/gh-wipe.ps1" -OutFile $DestPs1 -UseBasicParsing

$CmdWrapper = "@echo off`r`nif /I `"%~1`"==`"--help`" (`r`n  powershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0gh-wipe.ps1`" -Help`r`n) else (`r`n  powershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0gh-wipe.ps1`" %*`r`n)`r`n"
Set-Content -Path (Join-Path $InstallDir "gh-wipe.cmd") -Value $CmdWrapper -Encoding ASCII
Write-Ok "Downloaded BladeWiper"

$UserPath = [Environment]::GetEnvironmentVariable("PATH", "User")
$PathContainsInstallDir = $false
foreach ($PathEntry in ($UserPath -split ";")) {
    if ([string]::Equals($PathEntry, $InstallDir, [StringComparison]::OrdinalIgnoreCase)) {
        $PathContainsInstallDir = $true
        break
    }
}
if (-not $PathContainsInstallDir) {
    $UserPath = (@($InstallDir, $UserPath) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) -join ";"
    [Environment]::SetEnvironmentVariable("PATH", $UserPath, "User")
    Write-Ok "Added to PATH"
} else {
    Write-Ok "Already in PATH"
}
$env:PATH = "$InstallDir;$env:PATH"
if (-not (Get-Command gh-wipe -ErrorAction SilentlyContinue)) {
    Write-Fail "Installed gh-wipe.cmd but PowerShell cannot resolve it. Close and reopen PowerShell, then run 'gh-wipe'."
}

Write-Host ""
Write-Ok "BladeWiper installed!"
Write-Host ""
Write-Host "The default menu lists personal repositories and organizations."
Write-Host "Select a [ORG] entry to browse that organization's repositories."
Write-Host ""
Write-Host "  gh-wipe" -ForegroundColor Cyan -NoNewline
Write-Host "                  select a repository"
Write-Host "  gh-wipe update" -ForegroundColor Cyan -NoNewline
Write-Host "           update BladeWiper"
Write-Host "  gh-wipe uninstall" -ForegroundColor Cyan -NoNewline
Write-Host "        remove BladeWiper"
Write-Host "  gh-wipe help" -ForegroundColor Cyan -NoNewline
Write-Host "             show all commands and options"
Write-Host ""
