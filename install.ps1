$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$SourceScript = Join-Path $ScriptDir "bin\gh-wipe.ps1"
$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\gh-wipe"

New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Copy-Item -Path $SourceScript -Destination (Join-Path $InstallDir "gh-wipe.ps1") -Force

$CmdWrapper = "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0gh-wipe.ps1`" %*`r`n"
Set-Content -Path (Join-Path $InstallDir "gh-wipe.cmd") -Value $CmdWrapper -Encoding ASCII

$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($UserPath -notlike "*$InstallDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$UserPath;$InstallDir", "User")
    Write-Host "Added $InstallDir to your User PATH. Restart your terminal to use 'gh-wipe' globally." -ForegroundColor Yellow
}

Write-Host "Installed gh-wipe to $InstallDir" -ForegroundColor Green
