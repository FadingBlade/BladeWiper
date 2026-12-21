#!/usr/bin/env sh
# BladeWiper installer - Linux / macOS
# Usage: curl -fsSL https://raw.githubusercontent.com/FadingBlade/BladeWiper/main/install.sh | sh

set -e

REPO="https://raw.githubusercontent.com/FadingBlade/BladeWiper/main"

RED='\033[0;31m'; GRN='\033[0;32m'; YEL='\033[0;33m'; CYN='\033[0;36m'
BOLD='\033[1m'; RST='\033[0m'
say()  { printf "${CYN}▸${RST} %s\n" "$1"; }
ok()   { printf "${GRN}✓${RST} %s\n" "$1"; }
warn() { printf "${YEL}!${RST} %s\n" "$1"; }
fail() { printf "${RED}✗${RST} %s\n" "$1"; exit 1; }

echo ""
printf "%s" "${BOLD}${CYN}BladeWiper installer${RST} - GitHub history & contributor wiper\n"
echo ""

if command -v git >/dev/null 2>&1; then
    ok "Git: $(git --version 2>&1)"
else
    say "Installing Git..."
    case "$(uname -s 2>/dev/null)" in
        Darwin*)
            if command -v brew >/dev/null 2>&1; then brew install git
            else xcode-select --install >/dev/null 2>&1 || true
            fi ;;
        *)
            if command -v apt-get >/dev/null 2>&1; then
                sudo apt-get update -qq && sudo apt-get install -y git
            elif command -v dnf >/dev/null 2>&1; then sudo dnf install -y git
            elif command -v pacman >/dev/null 2>&1; then sudo pacman -S --noconfirm git
            else fail "Could not auto-install Git. Install Git and re-run."
            fi ;;
    esac
    command -v git >/dev/null 2>&1 || fail "Git is still not available."
fi

if command -v gh >/dev/null 2>&1; then
    ok "GitHub CLI: $(gh --version 2>/dev/null | head -n 1)"
else
    say "Installing GitHub CLI..."
    case "$(uname -s 2>/dev/null)" in
        Darwin*)
            if command -v brew >/dev/null 2>&1; then brew install gh
            else fail "Homebrew is required to install GitHub CLI on macOS."
            fi ;;
        *)
            if command -v apt-get >/dev/null 2>&1; then
                if command -v sudo >/dev/null 2>&1; then
                    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /usr/share/keyrings/githubcli-archive-keyring.gpg >/dev/null
                    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
                    sudo apt-get update -qq && sudo apt-get install -y gh
                else
                    fail "sudo is required to install GitHub CLI."
                fi
            elif command -v dnf >/dev/null 2>&1; then
                sudo dnf install -y 'dnf-command(config-manager)'
                sudo dnf config-manager --add-repo https://cli.github.com/packages/rpm/gh-cli.repo
                sudo dnf install -y gh
            elif command -v pacman >/dev/null 2>&1; then sudo pacman -S --noconfirm github-cli
            else fail "Could not auto-install GitHub CLI."
            fi ;;
    esac
    command -v gh >/dev/null 2>&1 || fail "GitHub CLI is still not available."
fi

if ! gh auth status >/dev/null 2>&1; then
    warn "GitHub CLI is not authenticated."
    say "Starting GitHub authentication..."
    gh auth login
fi
gh auth status >/dev/null 2>&1 || fail "GitHub authentication is required."
ok "GitHub CLI authenticated"

if [ -z "$(git config --get user.name || true)" ]; then
    printf "  Git user name: "; read -r git_name
    [ -n "$git_name" ] || fail "Git user name is required."
    git config --global user.name "$git_name"
fi
if [ -z "$(git config --get user.email || true)" ]; then
    printf "  Git user email: "; read -r git_email
    [ -n "$git_email" ] || fail "Git user email is required."
    git config --global user.email "$git_email"
fi
ok "Git identity configured"

for dir in "$HOME/.local/bin" "$HOME/bin" "/usr/local/bin"; do
    mkdir -p "$dir" 2>/dev/null || true
    if [ -w "$dir" ]; then INSTALL_DIR="$dir"; break; fi
done
if [ -z "${INSTALL_DIR:-}" ]; then
    mkdir -p "$HOME/.local/bin"
    INSTALL_DIR="$HOME/.local/bin"
fi
say "Installing to: $INSTALL_DIR"

if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$REPO/bin/gh-wipe.sh" -o "$INSTALL_DIR/gh-wipe.sh"
else
    fail "curl is required."
fi
chmod +x "$INSTALL_DIR/gh-wipe.sh"
ln -sf "$INSTALL_DIR/gh-wipe.sh" "$INSTALL_DIR/gh-wipe"
ok "Downloaded BladeWiper"

case ":$PATH:" in
    *":$INSTALL_DIR:"*) ok "Already in PATH" ;;
    *)
        warn "$INSTALL_DIR not in PATH - adding now..."
        if [ -n "${ZSH_VERSION:-}" ] || [ "$(basename "${SHELL:-}")" = "zsh" ]; then
            PROFILE="$HOME/.zshrc"
        elif [ -f "$HOME/.bash_profile" ]; then PROFILE="$HOME/.bash_profile"
        else PROFILE="$HOME/.bashrc"
        fi
        # shellcheck disable=SC2016
        printf '\n# BladeWiper\nexport PATH="%s:$PATH"\n' "$INSTALL_DIR" >> "$PROFILE"
        ok "Added to $PROFILE"
        warn "Run: source $PROFILE (or open a new terminal)"
        ;;
esac

echo ""
ok "BladeWiper installed!"
echo ""
echo "The default menu lists your personal repositories and organizations."
echo "Select a [ORG] entry to browse that organization's repositories."
echo ""
printf '%b' "  ${CYN}gh-wipe${RST}                  select a repository\n"
printf '%b' "  ${CYN}gh-wipe update${RST}           update BladeWiper\n"
printf '%b' "  ${CYN}gh-wipe uninstall${RST}        remove BladeWiper\n"
printf '%b' "  ${CYN}gh-wipe help${RST}             show all commands and options\n"
echo ""
