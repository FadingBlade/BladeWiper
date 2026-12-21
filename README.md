# BladeWiper

<div align="center">

**FADING BLADE · SOFTWARE**

[Organization](https://github.com/FadingBlade) · [Repository](https://github.com/FadingBlade/BladeWiper) · [Report an issue](https://github.com/FadingBlade/BladeWiper/issues)

</div>

---

A GitHub repository maintenance utility that can rewrite a repository's default-branch history and optionally remove non-default branches and tags. It does not manage collaborators.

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

### Bash / macOS / Linux / Git Bash

```
gh-wipe                           list personal repositories and organizations
gh-wipe --org <name>              open one organization's repositories
gh-wipe --all                     also list organization repositories in the main menu
gh-wipe --keep-refs               keep non-default branches and tags
gh-wipe --no-cache-refresh        skip the contributor-cache refresh
gh-wipe update                    update BladeWiper
gh-wipe uninstall                 remove BladeWiper
gh-wipe help                      show all commands and options
gh-wipe --help                    show all commands and options
gh-wipe -h                        short help option
```

### Windows PowerShell

```
gh-wipe                           list personal repositories and organizations
gh-wipe -Org <name>               open one organization's repositories
gh-wipe -All                      also list organization repositories in the main menu
gh-wipe -KeepRefs                 keep non-default branches and tags
gh-wipe -NoCacheRefresh           skip the contributor-cache refresh
gh-wipe update                    update BladeWiper
gh-wipe uninstall                 remove BladeWiper
gh-wipe help                      show all commands and options
gh-wipe --help                    show all commands and options
gh-wipe -Help                     PowerShell help option
gh-wipe -Update                   PowerShell update option
gh-wipe -Uninstall                PowerShell uninstall option
```

Organizations appear as distinct `[ORG]` entries in the normal `gh-wipe` menu. Select an organization's number to open its repository list; no extra flag is needed.

---

## Usage

1. Pick a personal repository, or select a visually marked organization to browse its repositories.
2. Enter the number for the target repository.
3. Choose whether to delete all non-default branches and tags.
4. Type the exact `owner/repo` name to confirm.

The tool rewrites the default branch into one clean commit, force-pushes it, and can temporarily toggle the default branch to refresh GitHub's contributor cache.
If organizations are missing, grant the GitHub CLI organization-read scope with `gh auth refresh -s read:org`.

---

## Safety

- Rewriting history changes commit IDs. Collaborators with existing clones may need to re-clone or reset their local branches.
- The tool asks whether to delete non-default branches and tags; the default answer is yes. Use `--keep-refs` / `-KeepRefs` to keep them.
- Branch protection that blocks force-pushes must be adjusted before wiping.
- GitHub's contributor list may take a few minutes to refresh.

---

## Requirements

- Git (installer handles this)
- GitHub CLI (installer handles this)
- `gh auth login` (the installer offers to authenticate if needed)
- Works entirely through Git and GitHub CLI

---

## Uninstall

**Linux / macOS:** Run `gh-wipe uninstall`. For manual removal, delete `gh-wipe` and `gh-wipe.sh` from the installation directory (usually `~/.local/bin`).

**Windows:** Run `gh-wipe uninstall`, or delete `%LOCALAPPDATA%\Programs\gh-wipe` and remove it from PATH.

---

---

---

<div align="center">

**FADING BLADE · SOFTWARE**

[Organization](https://github.com/FadingBlade) · [All repositories](https://github.com/orgs/FadingBlade/repositories)

</div>

---

<div align="center">

**FADINGBLADE · SOFTWARE**

[Organization](https://github.com/FadingBlade) · [All repositories](https://github.com/orgs/FadingBlade/repositories)

</div>
