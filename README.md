# GitHub History & Contributor Wiper (`gh-wipe`)

A cross-platform, interactive CLI tool to clean a GitHub repository's commit history and reset its **Contributors** list while preserving Stars, Issues, Pull Requests, Wikis, and GitHub Pages settings.

## Features

* **Interactive Repository Browser:** Automatically fetches your personal and organization repositories via the GitHub CLI (`gh`) and presents a numbered selection menu.
* **Cross-Platform Support:** Includes native production-ready scripts for **Linux / macOS / Git Bash** (`bin/gh-wipe.sh`) and **Windows PowerShell** (`bin/gh-wipe.ps1`).
* **Thorough Cleanup:** Rewrites the default branch into a single fresh commit and optionally deletes all secondary branches and tags so no hidden contributor metadata remains.
* **Safety First:** Requires typing the exact `owner/repo` slug before executing any destructive force-push, and operates inside isolated temporary workspaces that automatically self-clean.
* **GitHub Cache Busting:** Includes an option to automatically toggle the repository's default branch via the GitHub API to force GitHub's Contributors sidebar cache to refresh.

## Prerequisites

1. **[Git](https://git-scm.com/)** installed and configured (`user.name` and `user.email` set).
2. **[GitHub CLI (`gh`)](https://cli.github.com/)** installed and authenticated:
   ```bash
   gh auth login
   ```

## Installation

### Option 1: Run Directly from Clone
```bash
git clone https://github.com/YOUR-USERNAME/github-history-wiper.git
cd github-history-wiper
chmod +x install.sh bin/gh-wipe.sh
./bin/gh-wipe.sh
```

### Option 2: Install Globally (`gh-wipe` command)
* **macOS / Linux:**
  ```bash
  ./install.sh
  gh-wipe
  ```
* **Windows (PowerShell):**
  ```powershell
  .\install.ps1
  gh-wipe
  ```

## Usage

Run `gh-wipe` (or `./bin/gh-wipe.sh` / `.\bin\gh-wipe.ps1`) in your terminal:

1. Choose whether to list **personal repositories**, **organization repositories**, or **both**.
2. Enter the **number** corresponding to the target repository.
3. Choose whether to **delete all non-default branches and tags** (recommended if the contributor committed to other branches).
4. Type the exact `owner/repo` name to confirm.
5. Let the tool clone, strip `.git`, create a clean initial commit, force-push, and optionally refresh GitHub's contributor cache.

## Command-Line Flags

### Bash (`gh-wipe.sh`)
* `--org <ORG_NAME>`: Fetch repositories from a specific GitHub organization.
* `--all`: Fetch both personal and accessible organization repositories.
* `--keep-refs`: Keep secondary branches and tags instead of prompting to delete them.
* `--no-cache-refresh`: Skip the automated default-branch toggle cache refresh.
* `--help`: Display usage instructions.

### PowerShell (`gh-wipe.ps1`)
* `-Org <ORG_NAME>`: Fetch repositories from a specific GitHub organization.
* `-All`: Fetch both personal and accessible organization repositories.
* `-KeepRefs`: Keep secondary branches and tags.
* `-NoCacheRefresh`: Skip the automated default-branch toggle cache refresh.

## Caveats & Safety Notes

* **Destructive Operation:** Rewriting Git history changes commit SHA hashes. Any collaborators who have cloned or forked the repository will need to re-clone or hard-reset their local copies.
* **Branch Protection Rules:** If your default branch has branch protection rules enabled (e.g., blocking force pushes), temporarily disable force-push protection in **Settings > Branches** before running this tool.

## License

MIT License — see [LICENSE](LICENSE) for details.
