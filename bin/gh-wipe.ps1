<#
.SYNOPSIS
    GitHub History & Contributor Wiper (PowerShell Edition)
.DESCRIPTION
    Lists your GitHub repositories via GitHub CLI (gh), lets you pick one by number,
    wipes its commit history into a single clean commit, and force-pushes it back.
#>

[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [string]$Command = "",
    [string]$Org = "",
    [switch]$All,
    [switch]$KeepRefs,
    [switch]$NoCacheRefresh,
    [switch]$Help,
    [switch]$Update,
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$Version = "1.1.0"

if ($Command -eq "update") { $Update = $true }
if ($Command -eq "uninstall") { $Uninstall = $true }
if ($Command -eq "help" -or $Command -eq "--help" -or $Command -eq "-h") { $Help = $true }

if ($Update) {
    Write-Host "Updating BladeWiper..."
    $InstallDir = Join-Path $env:LOCALAPPDATA "Programs\gh-wipe"
    Invoke-WebRequest -Uri "https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/bin/gh-wipe.ps1" -OutFile (Join-Path $InstallDir "gh-wipe.ps1") -UseBasicParsing
    Write-Host "BladeWiper updated." -ForegroundColor Green
    exit 0
}

if ($Uninstall) {
    Write-Host "Uninstalling BladeWiper..."
    $InstallDir = Join-Path $env:LOCALAPPDATA "Programs\gh-wipe"
    Remove-Item -Path $InstallDir -Recurse -Force -ErrorAction SilentlyContinue
    $UserPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    $newPath = ($UserPath -split ";" | Where-Object { $_ -and $_ -ne $InstallDir }) -join ";"
    [Environment]::SetEnvironmentVariable("PATH", $newPath, "User")
    Write-Host "BladeWiper uninstalled." -ForegroundColor Green
    exit 0
}

if ($Help) {
    Write-Host "BladeWiper usage:"
    Write-Host "  gh-wipe"
    Write-Host "Organizations appear as marked entries; select one to browse its repositories."
    Write-Host "  gh-wipe update"
    Write-Host "  gh-wipe uninstall"
    Write-Host "  gh-wipe help"
    Write-Host "  gh-wipe --help (CMD wrapper)"
    Write-Host "  gh-wipe -Org <name>"
    Write-Host "  gh-wipe -All  (also list organization repositories in the main menu)"
    Write-Host "  gh-wipe -KeepRefs"
    Write-Host "  gh-wipe -NoCacheRefresh"
    Write-Host "  gh-wipe -Update"
    Write-Host "  gh-wipe -Uninstall"
    Write-Host "  gh-wipe -Help"
    exit 0
}

function Test-CommandExists {
    param([string]$Name)
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

if (-not (Test-CommandExists "git")) {
    Write-Error "Required tool 'git' is not installed or not in PATH."
    exit 1
}

if (-not (Test-CommandExists "gh")) {
    Write-Error "Required tool 'gh' (GitHub CLI) is not installed. Install via 'winget install --id GitHub.cli'."
    exit 1
}

gh auth status 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Error "GitHub CLI is not authenticated. Run 'gh auth login' first."
    exit 1
}

$gitName = git config --get user.name
$gitEmail = git config --get user.email
if ([string]::IsNullOrWhiteSpace($gitName) -or [string]::IsNullOrWhiteSpace($gitEmail)) {
    Write-Error "Git user.name and user.email must be configured before committing."
    exit 1
}

Write-Host "=== GitHub History & Contributor Wiper (v$Version) ===" -ForegroundColor Cyan
function Get-RepositoryList {
    param([string]$Owner)

    $ghArgs = @("repo", "list")
    if (-not [string]::IsNullOrWhiteSpace($Owner)) { $ghArgs += $Owner }
    $ghArgs += @("--limit", "1000", "--json", "nameWithOwner,url,isPrivate")
    $json = (& gh @ghArgs 2>$null | Out-String)
    if ($LASTEXITCODE -ne 0) {
        $ownerDescription = if ($Owner) { " for '$Owner'" } else { "" }
        throw "Could not fetch repositories$ownerDescription. Check your GitHub access."
    }
    if ([string]::IsNullOrWhiteSpace($json)) { return @() }
    $parsed = ConvertFrom-Json -InputObject $json
    return @($parsed)
}

function Get-OrganizationList {
    $output = & gh org list --limit 1000 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Could not list organizations. Run 'gh auth refresh -s read:org' and try again."
    }
    return @($output | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { $_.Trim() })
}

Write-Host "Fetching repositories and organizations..."
$repos = @()
$orgs = @()
if (-not [string]::IsNullOrWhiteSpace($Org)) {
    try { $repos = @(Get-RepositoryList -Owner $Org) }
    catch { Write-Error $_.Exception.Message; exit 1 }
}
else {
    try {
        $repos = @(Get-RepositoryList)
        $orgs = @(Get-OrganizationList)
    }
    catch {
        if ($_.Exception.Message -like "Could not list organizations*") {
            Write-Warning $_.Exception.Message
        }
        else {
            Write-Error $_.Exception.Message
            exit 1
        }
    }

    if ($All) {
        foreach ($organization in $orgs) {
            try { $repos += @(Get-RepositoryList -Owner $organization) }
            catch { Write-Error $_.Exception.Message; exit 1 }
        }
    }
}

$uniqueRepos = @()
$seen = @{}
foreach ($item in $repos) {
    if ($item -and -not $seen.ContainsKey($item.nameWithOwner)) {
        $seen[$item.nameWithOwner] = $true
        $uniqueRepos += $item
    }
}
$repos = $uniqueRepos

if ($repos.Count -eq 0 -and $orgs.Count -eq 0) {
    Write-Host "No repositories or organizations found." -ForegroundColor Yellow
    exit 0
}

$selected = $null
while (-not $selected) {
    $menuItems = @()
    Write-Host ""
    Write-Host "Select a repository or organization to browse:" -ForegroundColor White
    for ($i = 0; $i -lt $repos.Count; $i++) {
        $vis = if ($repos[$i].isPrivate) { "private" } else { "public" }
        $num = "{0,3}" -f ($menuItems.Count + 1)
        Write-Host ("  {0}) {1,-42} [{2}]" -f $num, $repos[$i].nameWithOwner, $vis)
        $menuItems += [pscustomobject]@{ Type = "Repository"; Value = $repos[$i] }
    }
    if ($orgs.Count -gt 0) {
        Write-Host "Organizations (select to browse):" -ForegroundColor White
        foreach ($organization in $orgs) {
            $num = "{0,3}" -f ($menuItems.Count + 1)
            Write-Host ("  {0}) [ORG] {1}" -f $num, $organization) -ForegroundColor Magenta
            $menuItems += [pscustomobject]@{ Type = "Organization"; Value = $organization }
        }
    }
    Write-Host "    0) Cancel"
    Write-Host ""

    $choiceInput = Read-Host "Enter a number"
    $choice = 0
    if (-not [int]::TryParse($choiceInput, [ref]$choice) -or $choice -lt 0 -or $choice -gt $menuItems.Count) {
        Write-Warning "Invalid selection. Choose a number from 0 to $($menuItems.Count)."
        continue
    }
    if ($choice -eq 0) {
        Write-Host "Cancelled."
        exit 0
    }

    $selectedItem = $menuItems[$choice - 1]
    if ($selectedItem.Type -eq "Repository") {
        $selected = $selectedItem.Value
        break
    }

    $organization = $selectedItem.Value
    try { $orgRepos = @(Get-RepositoryList -Owner $organization) }
    catch {
        Write-Warning $_.Exception.Message
        continue
    }
    if ($orgRepos.Count -eq 0) {
        Write-Host "No repositories found for $organization." -ForegroundColor Yellow
        continue
    }

    while (-not $selected) {
        Write-Host ""
        Write-Host "Repositories in $organization" -ForegroundColor Magenta
        for ($i = 0; $i -lt $orgRepos.Count; $i++) {
            $vis = if ($orgRepos[$i].isPrivate) { "private" } else { "public" }
            $num = "{0,3}" -f ($i + 1)
            Write-Host ("  {0}) {1,-42} [{2}]" -f $num, $orgRepos[$i].nameWithOwner, $vis)
        }
        Write-Host "    0) Back to repositories and organizations"
        $choiceInput = Read-Host "Enter repository number"
        $choice = 0
        if (-not [int]::TryParse($choiceInput, [ref]$choice) -or $choice -lt 0 -or $choice -gt $orgRepos.Count) {
            Write-Warning "Invalid selection. Choose a number from 0 to $($orgRepos.Count)."
            continue
        }
        if ($choice -eq 0) { break }
        $selected = $orgRepos[$choice - 1]
    }
}

$repoName = $selected.nameWithOwner
$repoUrl = $selected.url

$deleteOtherRefs = $false
if (-not $KeepRefs) {
    Write-Host ""
    $refAns = Read-Host "Also delete all non-default branches and tags so no hidden commits remain? [Y/n]"
    if ([string]::IsNullOrWhiteSpace($refAns) -or $refAns -match "^[Yy]$") {
        $deleteOtherRefs = $true
    }
}

Write-Host ""
Write-Host "WARNING: DESTRUCTIVE ACTION" -ForegroundColor Red
Write-Host "This will permanently wipe ALL commit history and contributors on '$repoName'."
if ($deleteOtherRefs) {
    Write-Host "All secondary branches and tags on '$repoName' will also be deleted."
}
Write-Host ""
$confirm = Read-Host "Type '$repoName' to confirm"

if ($confirm -ne $repoName) {
    Write-Host "Confirmation did not match. Aborted without changes." -ForegroundColor Yellow
    exit 0
}

$tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("gh-wipe-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempDir | Out-Null

try {
    $repoDir = Join-Path $tempDir "repo"
    Write-Host ""
    Write-Host "Cloning $repoName into isolated workspace..."
    gh repo clone $repoName $repoDir -- --depth 1 --quiet

    Push-Location $repoDir
    try {
        $defaultBranch = (git symbolic-ref --short HEAD).Trim()

        if ($deleteOtherRefs) {
            Write-Host "Checking for secondary branches and tags..."
            $heads = git ls-remote --heads origin | ForEach-Object { ($_ -split "`t")[1] -replace "^refs/heads/", "" } | Where-Object { $_ -and $_ -ne $defaultBranch }
            foreach ($br in $heads) {
                Write-Host "  Deleting remote branch: $br"
                git push origin --delete $br --quiet 2>$null
            }

            $tags = git ls-remote --tags origin | ForEach-Object { ($_ -split "`t")[1] -replace "^refs/tags/", "" } | Where-Object { $_ -and $_ -notmatch "\^\{\}$" }
            foreach ($tg in $tags) {
                Write-Host "  Deleting remote tag: $tg"
                git push origin --delete $tg --quiet 2>$null
            }
        }

        Write-Host "Rewriting history into a single clean commit..."
        Remove-Item -Path ".git" -Recurse -Force
        git init --quiet
        git checkout -b $defaultBranch --quiet
        git add -A
        git commit -m "Initial commit" --quiet

        git remote add origin $repoUrl
        Write-Host "Force-pushing clean history to origin/$defaultBranch..."
        git push -u --force origin $defaultBranch --quiet

        if (-not $NoCacheRefresh) {
            Write-Host "Triggering GitHub contributor cache refresh..."
            $tmpBranch = "cache-refresh-" + [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
            git checkout -b $tmpBranch --quiet
            git push -u origin $tmpBranch --quiet
            if ($LASTEXITCODE -eq 0) {
                gh api -X PATCH "repos/$repoName" -f default_branch=$tmpBranch --silent 2>$null
                Start-Sleep -Seconds 2
                gh api -X PATCH "repos/$repoName" -f default_branch=$defaultBranch --silent 2>$null
                git push origin --delete $tmpBranch --quiet 2>$null
            }
        }
    }
    finally {
        Pop-Location
    }

    Write-Host ""
    Write-Host "Success! Repository '$repoName' has been reset to a clean single-commit state." -ForegroundColor Green
    Write-Host "Note: GitHub's Contributors sidebar may take 1-2 minutes to reflect the cleared cache."
}
finally {
    if (Test-Path $tempDir) {
        Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
