#!/usr/bin/env bash
set -euo pipefail

VERSION="1.0.0"
ORG_FILTER=""
INCLUDE_ALL=false
KEEP_REFS=false
NO_CACHE_REFRESH=false

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

if [[ "$#" -eq 1 && "$1" == "update" ]]; then
  echo "Updating BladeWiper..."
  INSTALL_DIR="${HOME}/.local/bin"
  mkdir -p "$INSTALL_DIR"
  curl -fsSL "https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/bin/gh-wipe.sh" -o "${INSTALL_DIR}/gh-wipe.sh"
  chmod +x "${INSTALL_DIR}/gh-wipe.sh"
  ln -sf "${INSTALL_DIR}/gh-wipe.sh" "${INSTALL_DIR}/gh-wipe"
  echo "BladeWiper updated."
  exit 0
fi

if [[ "$#" -eq 1 && "$1" == "uninstall" ]]; then
  echo "Uninstalling BladeWiper..."
  rm -f "${HOME}/.local/bin/gh-wipe" "${HOME}/.local/bin/gh-wipe.sh"
  rm -f "${HOME}/bin/gh-wipe" "${HOME}/bin/gh-wipe.sh"
  echo "BladeWiper uninstalled."
  exit 0
fi

print_help() {
  cat <<EOF
GitHub History & Contributor Wiper (v${VERSION})

Usage: $(basename "$0") [OPTIONS]

Options:
  --org <name>         List repositories for a specific GitHub organization
  --all                List both personal and organization repositories
  --keep-refs          Do not delete non-default branches and tags
  --no-cache-refresh   Skip toggling default branch to clear GitHub contributor cache
  -h, --help           Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --org)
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

fetch_repos() {
  local target="$1"
  if [[ -z "$target" ]]; then
    gh repo list --limit 200 --json nameWithOwner,url,isPrivate --jq '.[] | "\(.nameWithOwner)|\(.url)|\(.isPrivate)"'
  else
    gh repo list "$target" --limit 200 --json nameWithOwner,url,isPrivate --jq '.[] | "\(.nameWithOwner)|\(.url)|\(.isPrivate)"'
  fi
}

echo "Fetching repositories..."

if [[ -n "$ORG_FILTER" ]]; then
  while IFS= read -r line; do [[ -n "$line" ]] && REPOS+=("$line"); done < <(fetch_repos "$ORG_FILTER")
elif [[ "$INCLUDE_ALL" == true ]]; then
  while IFS= read -r line; do [[ -n "$line" ]] && REPOS+=("$line"); done < <(fetch_repos "")
  while IFS= read -r org; do
    if [[ -n "$org" ]]; then
      while IFS= read -r line; do [[ -n "$line" ]] && REPOS+=("$line"); done < <(fetch_repos "$org")
    fi
  done < <(gh org list 2>/dev/null || true)
else
  while IFS= read -r line; do [[ -n "$line" ]] && REPOS+=("$line"); done < <(fetch_repos "")
fi

# Deduplicate while preserving order
UNIQUE_REPOS=()
SEEN="|"
for entry in "${REPOS[@]}"; do
  slug="${entry%%|*}"
  if [[ "$SEEN" != *"|$slug|"* ]]; then
    SEEN="${SEEN}${slug}|"
    UNIQUE_REPOS+=("$entry")
  fi
done

if [[ ${#UNIQUE_REPOS[@]} -eq 0 ]]; then
  echo -e "${YELLOW}No repositories found.${NC}"
  exit 0
fi

echo ""
echo -e "${BOLD}Select a repository to wipe:${NC}"
for i in "${!UNIQUE_REPOS[@]}"; do
  IFS='|' read -r name url is_private <<< "${UNIQUE_REPOS[$i]}"
  visibility="public"
  [[ "$is_private" == "true" ]] && visibility="private"
  printf "  ${CYAN}%3d)${NC} %-42s ${YELLOW}[%s]${NC}\n" $((i + 1)) "$name" "$visibility"
done
echo -e "  ${CYAN}  0)${NC} Cancel"
echo ""

read -rp "Enter repository number: " CHOICE

if ! [[ "$CHOICE" =~ ^[0-9]+$ ]] || [[ "$CHOICE" -lt 0 ]] || [[ "$CHOICE" -gt ${#UNIQUE_REPOS[@]} ]]; then
  echo -e "${RED}Invalid selection. Aborting.${NC}" >&2
  exit 1
fi

if [[ "$CHOICE" -eq 0 ]]; then
  echo "Cancelled."
  exit 0
fi

SELECTED="${UNIQUE_REPOS[$((CHOICE - 1))]}"
IFS='|' read -r REPO_NAME REPO_URL _ <<< "$SELECTED"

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
