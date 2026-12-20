# BladeWiper
GitHub history and contributor wiper.

## Install

**Linux / macOS:**
```sh
curl -fsSL https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/install.sh | sh
```

**Windows PowerShell:**
```powershell
irm https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/install.ps1 | iex
```

The installer detects your OS, installs Git and GitHub CLI if needed, configures Git identity when missing, and adds the `gh-wipe` command to your PATH.

---

## Commands

```
gh-wipe                  select a repository and wipe its history
gh-wipe update           update BladeWiper
gh-wipe uninstall        remove BladeWiper
gh-wipe --help           show command-line options
```

---

## Usage

1. Pick a personal repository, or select a visually marked organization to browse its repositories.
2. Enter the number for the target repository.
3. Choose whether to delete all non-default branches and tags.
4. Type the exact `owner/repo` name to confirm.

The tool rewrites the default branch into one clean commit, force-pushes it, and can temporarily toggle the default branch to refresh GitHub's contributor cache.
If organizations are missing, grant the GitHub CLI organization-read scope with `gh auth refresh -s read:org`.

## Command-Line Flags

### Bash

* `--org <ORG_NAME>`: Open the repository list for a specific organization.
* `--all`: Also list organization repositories alongside organization entries.
* `--keep-refs`: Keep secondary branches and tags.
* `--no-cache-refresh`: Skip the contributor-cache refresh.

### PowerShell

* `-Org <ORG_NAME>`: Open the repository list for a specific organization.
* `-All`: Also list organization repositories alongside organization entries.
* `-KeepRefs`: Keep secondary branches and tags.
* `-NoCacheRefresh`: Skip the contributor-cache refresh.

---

## Requirements

- Git (installer handles this)
- GitHub CLI (installer handles this)
- `gh auth login` (the installer offers to authenticate if needed)
- Works entirely through Git and GitHub CLI

---

## Uninstall

**Linux / macOS:** `rm ~/.local/bin/gh-wipe ~/.local/bin/gh-wipe.sh`

**Windows:** Delete `%LOCALAPPDATA%\Programs\gh-wipe` and remove it from PATH.

Or run `gh-wipe uninstall`.
