#!/usr/bin/env bash
set -euo pipefail

VERSION="1.1.0"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ORG_FILTER=""
INCLUDE_ALL=false
KEEP_REFS=false
NO_CACHE_REFRESH=false

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

if [[ "$#" -eq 1 && "$1" == "update" ]]; then
  echo "Updating BladeWiper..."
  INSTALL_DIR="$SCRIPT_DIR"
  [[ "$(basename -- "${BASH_SOURCE[0]}")" == "gh-wipe" ]] || INSTALL_DIR="${HOME}/.local/bin"
  mkdir -p "$INSTALL_DIR"
  curl -fsSL "https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/bin/gh-wipe.sh" -o "${INSTALL_DIR}/gh-wipe.sh"
  chmod +x "${INSTALL_DIR}/gh-wipe.sh"
  ln -sf "${INSTALL_DIR}/gh-wipe.sh" "${INSTALL_DIR}/gh-wipe"
  echo "BladeWiper updated."
  exit 0
fi

if [[ "$#" -eq 1 && "$1" == "uninstall" ]]; then
  echo "Uninstalling BladeWiper..."
  INSTALL_DIR="$SCRIPT_DIR"
  [[ "$(basename -- "${BASH_SOURCE[0]}")" == "gh-wipe" ]] || INSTALL_DIR="${HOME}/.local/bin"
  rm -f "${INSTALL_DIR}/gh-wipe" "${INSTALL_DIR}/gh-wipe.sh"
  echo "BladeWiper uninstalled."
  exit 0
fi

print_help() {
  cat <<EOF
GitHub History & Contributor Wiper (v${VERSION})

Usage: $(basename "$0") [OPTIONS]
By default, personal repositories are listed directly and organizations appear as
separate entries that open their repositories.

Commands:
  gh-wipe              Browse repositories and organizations
  gh-wipe update       Update BladeWiper
  gh-wipe uninstall    Remove BladeWiper
  gh-wipe help         Show all commands and options
  gh-wipe --help       Show all commands and options

Options:
  --org <name>         Open the repository list for a specific organization
  --all                Also list organization repositories alongside organizations
  --keep-refs          Do not delete non-default branches and tags
  --no-cache-refresh   Skip toggling default branch to clear GitHub contributor cache
  -h, --help           Show this help message
EOF
}

if [[ "$#" -eq 1 && "$1" == "help" ]]; then
  print_help
  exit 0
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --org)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo -e "${RED}Error: --org requires an organization name.${NC}" >&2
        exit 1
      fi
      ORG_FILTER="${2:-}"
      shift 2
      ;;
    --all)
      INCLUDE_ALL=true
      shift
      ;;
    --keep-refs)
      KEEP_REFS=true
      shift
      ;;
    --no-cache-refresh)
      NO_CACHE_REFRESH=true
      shift
      ;;
    -h|--help)
      print_help
      exit 0
      ;;
    *)
      echo -e "${RED}Unknown option: $1${NC}" >&2
      print_help
      exit 1
      ;;
  esac
done

# Prerequisite checks
for cmd in git gh; do
  if ! command -v "$cmd" &> /dev/null; then
    echo -e "${RED}Error: Required tool '$cmd' is not installed.${NC}" >&2
    exit 1
  fi
done

if ! gh auth status &> /dev/null; then
  echo -e "${RED}Error: GitHub CLI is not authenticated. Run 'gh auth login' first.${NC}" >&2
  exit 1
fi

if [[ -z "$(git config --get user.name || true)" || -z "$(git config --get user.email || true)" ]]; then
  echo -e "${RED}Error: Git user.name and user.email must be configured before committing.${NC}" >&2
  echo "Run: git config --global user.name "Your Name" && git config --global user.email "you@example.com""
  exit 1
fi

echo -e "${CYAN}${BOLD}=== GitHub History & Contributor Wiper (v${VERSION}) ===${NC}"

REPOS=()
ORGS=()
SEEN="|"

fetch_repos() {
  local target="$1"
  if [[ -z "$target" ]]; then
    gh repo list --limit 1000 --json nameWithOwner,url,isPrivate --jq '.[] | "\(.nameWithOwner)|\(.url)|\(.isPrivate)"'
  else
    gh repo list "$target" --limit 1000 --json nameWithOwner,url,isPrivate --jq '.[] | "\(.nameWithOwner)|\(.url)|\(.isPrivate)"'
  fi
}

add_repo() {
  local entry="$1"
  local slug="${entry%%|*}"
  if [[ "$SEEN" != *"|${slug}|"* ]]; then
    SEEN="${SEEN}${slug}|"
    REPOS+=("$entry")
  fi
}

load_repos() {
  local owner="$1"
  local result
  if ! result=$(fetch_repos "$owner"); then
    echo -e "${RED}Error: Could not fetch repositories${owner:+ for ${owner}}.${NC}" >&2
    return 1
  fi
  while IFS= read -r line; do
    [[ -n "$line" ]] && add_repo "$line"
  done <<< "$result"
}

echo "Fetching repositories and organizations..."
if [[ -n "$ORG_FILTER" ]]; then
  load_repos "$ORG_FILTER" || exit 1
else
  load_repos "" || exit 1
  if ORG_RESULT=$(gh org list --limit 1000 2>/dev/null); then
    while IFS= read -r org; do
      [[ -n "$org" ]] && ORGS+=("$org")
    done <<< "$ORG_RESULT"
  else
    echo -e "${YELLOW}Could not list organizations. Run 'gh auth refresh -s read:org' and try again.${NC}" >&2
  fi

  if [[ "$INCLUDE_ALL" == true ]]; then
    for org in "${ORGS[@]}"; do
      load_repos "$org" || exit 1
    done
  fi
fi

if [[ ${#REPOS[@]} -eq 0 && ${#ORGS[@]} -eq 0 ]]; then
  echo -e "${YELLOW}No repositories or organizations found.${NC}"
  exit 0
fi

SELECTED=""
REPO_NAME=""
REPO_URL=""
while [[ -z "$SELECTED" ]]; do
  echo ""
  echo -e "${BOLD}Select a repository or organization to browse:${NC}"
  MENU_TYPES=()
  MENU_VALUES=()
  for i in "${!REPOS[@]}"; do
    IFS='|' read -r name _ is_private <<< "${REPOS[$i]}"
    visibility="public"
    [[ "$is_private" == "true" ]] && visibility="private"
    MENU_TYPES+=("repo")
    MENU_VALUES+=("${REPOS[$i]}")
    printf "  ${CYAN}%3d)${NC} %-42s ${YELLOW}[%s]${NC}\n" $((i + 1)) "$name" "$visibility"
  done
  if [[ ${#ORGS[@]} -gt 0 ]]; then
    echo -e "${BOLD}Organizations (select to browse):${NC}"
    for org in "${ORGS[@]}"; do
      MENU_TYPES+=("org")
      MENU_VALUES+=("$org")
      printf "  ${MAGENTA}%3d)${NC} [ORG] %s\n" "${#MENU_TYPES[@]}" "$org"
    done
  fi
  printf '%b' "  ${CYAN}  0)${NC} Cancel\n\n"

  read -rp "Enter a number: " CHOICE
  if ! [[ "$CHOICE" =~ ^[0-9]+$ ]] || [[ "$CHOICE" -gt ${#MENU_TYPES[@]} ]]; then
    echo -e "${RED}Invalid selection. Choose a number from 0 to ${#MENU_TYPES[@]}.${NC}" >&2
    continue
  fi
  if [[ "$CHOICE" -eq 0 ]]; then
    echo "Cancelled."
    exit 0
  fi

  MENU_INDEX=$((CHOICE - 1))
  if [[ "${MENU_TYPES[$MENU_INDEX]}" == "repo" ]]; then
    SELECTED="${MENU_VALUES[$MENU_INDEX]}"
    IFS='|' read -r REPO_NAME REPO_URL _ <<< "$SELECTED"
    break
  fi

  ORG="${MENU_VALUES[$MENU_INDEX]}"
  ORG_REPOS=()
  if ! ORG_RESULT=$(fetch_repos "$ORG"); then
    echo -e "${RED}Could not fetch repositories for organization '${ORG}'. Check your GitHub access and try again.${NC}" >&2
    continue
  fi
  while IFS= read -r line; do
    [[ -n "$line" ]] && ORG_REPOS+=("$line")
  done <<< "$ORG_RESULT"
  if [[ ${#ORG_REPOS[@]} -eq 0 ]]; then
    echo -e "${YELLOW}No repositories found for ${ORG}.${NC}"
    continue
  fi

  while true; do
    echo ""
    echo -e "${BOLD}Repositories in ${MAGENTA}${ORG}${NC}"
    for i in "${!ORG_REPOS[@]}"; do
      IFS='|' read -r name _ is_private <<< "${ORG_REPOS[$i]}"
      visibility="public"
      [[ "$is_private" == "true" ]] && visibility="private"
      printf "  ${CYAN}%3d)${NC} %-42s ${YELLOW}[%s]${NC}\n" $((i + 1)) "$name" "$visibility"
    done
    printf '%b' "  ${CYAN}  0)${NC} Back to repositories and organizations\n\n"
    read -rp "Enter repository number: " CHOICE
    if ! [[ "$CHOICE" =~ ^[0-9]+$ ]] || [[ "$CHOICE" -gt ${#ORG_REPOS[@]} ]]; then
      echo -e "${RED}Invalid selection. Choose a number from 0 to ${#ORG_REPOS[@]}.${NC}" >&2
      continue
    fi
    if [[ "$CHOICE" -eq 0 ]]; then
      break
    fi
    SELECTED="${ORG_REPOS[$((CHOICE - 1))]}"
    IFS='|' read -r REPO_NAME REPO_URL _ <<< "$SELECTED"
    break
  done
done
DELETE_OTHER_REFS=false
if [[ "$KEEP_REFS" == false ]]; then
  echo ""
  read -rp "Also delete all non-default branches and tags so no hidden commits remain? [Y/n]: " REF_ANS
  REF_ANS="${REF_ANS:-Y}"
  if [[ "$REF_ANS" =~ ^[Yy]$ ]]; then
    DELETE_OTHER_REFS=true
  fi
fi

echo ""
echo -e "${RED}${BOLD}WARNING: DESTRUCTIVE ACTION${NC}"
echo -e "This will permanently wipe ALL commit history and contributors on ${BOLD}${REPO_NAME}${NC}."
if [[ "$DELETE_OTHER_REFS" == true ]]; then
  echo -e "All secondary branches and tags on ${BOLD}${REPO_NAME}${NC} will also be deleted."
fi
echo ""
read -rp "Type '${REPO_NAME}' to confirm: " CONFIRM

if [[ "$CONFIRM" != "$REPO_NAME" ]]; then
  echo -e "${YELLOW}Confirmation did not match. Aborted without changes.${NC}"
  exit 0
fi

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

echo ""
echo "Cloning ${REPO_NAME} into isolated workspace..."
gh repo clone "$REPO_NAME" "$TEMP_DIR/repo" -- --depth 1 --quiet
cd "$TEMP_DIR/repo"

DEFAULT_BRANCH=$(git symbolic-ref --short HEAD)

if [[ "$DELETE_OTHER_REFS" == true ]]; then
  echo "Checking for secondary branches and tags..."
  REMOTE_BRANCHES=$(git ls-remote --heads origin | awk '{print $2}' | sed 's|refs/heads/||' | grep -v "^${DEFAULT_BRANCH}$" || true)
  for br in $REMOTE_BRANCHES; do
    echo "  Deleting remote branch: $br"
    git push origin --delete "$br" --quiet || true
  done

  REMOTE_TAGS=$(git ls-remote --tags origin | awk '{print $2}' | sed 's|refs/tags/||' | grep -v '\^{}' || true)
  for tg in $REMOTE_TAGS; do
    echo "  Deleting remote tag: $tg"
    git push origin --delete "$tg" --quiet || true
  done
fi

echo "Rewriting history into a single clean commit..."
rm -rf .git
git init --quiet
git checkout -b "$DEFAULT_BRANCH" --quiet
git add -A
git commit -m "Initial commit" --quiet

git remote add origin "$REPO_URL"
echo "Force-pushing clean history to origin/${DEFAULT_BRANCH}..."
git push -u --force origin "$DEFAULT_BRANCH" --quiet

if [[ "$NO_CACHE_REFRESH" == false ]]; then
  echo "Triggering GitHub contributor cache refresh..."
  TMP_BRANCH="cache-refresh-$(date +%s)"
  if git checkout -b "$TMP_BRANCH" --quiet && git push -u origin "$TMP_BRANCH" --quiet; then
    gh api -X PATCH "repos/${REPO_NAME}" -f default_branch="$TMP_BRANCH" --silent || true
    sleep 2
    gh api -X PATCH "repos/${REPO_NAME}" -f default_branch="$DEFAULT_BRANCH" --silent || true
    git push origin --delete "$TMP_BRANCH" --quiet || true
  fi
fi

echo ""
echo -e "${GREEN}${BOLD}Success!${NC} Repository ${BOLD}${REPO_NAME}${NC} has been reset to a clean single-commit state."
echo "Note: GitHub's Contributors sidebar may take 1-2 minutes to reflect the cleared cache."
