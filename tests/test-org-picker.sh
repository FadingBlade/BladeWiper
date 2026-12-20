#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT
mkdir -p "$TEST_DIR/bin" "$TEST_DIR/home"

cat > "$TEST_DIR/bin/gh" <<'MOCK'
#!/usr/bin/env bash
set -e
case "$1" in
  auth)
    exit 0
    ;;
  org)
    if [[ "${MOCK_ORG_FAIL:-0}" == "1" ]]; then
      exit 1
    fi
    printf 'Team\n'
    ;;
  repo)
    printf 'repo list %s\n' "${3:-}" >> "$MOCK_GH_LOG"
    if [[ "${3:-}" == "Team" ]]; then
      printf 'FadingBlade/team-repo|https://github.com/FadingBlade/team-repo|false\n'
    else
      printf 'FadingBlade/personal-repo|https://github.com/FadingBlade/personal-repo|false\n'
    fi
    ;;
  *)
    echo "Unexpected gh command: $*" >&2
    exit 2
    ;;
esac
MOCK

cat > "$TEST_DIR/bin/git" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == "config" && "$2" == "--get" ]]; then
  printf 'test-user\n'
  exit 0
fi
echo "Unexpected git command: $*" >&2
exit 2
MOCK
cat > "$TEST_DIR/bin/curl" <<'MOCK'
#!/usr/bin/env bash
while (($#)); do
  if [[ "$1" == "-o" ]]; then
    destination="$2"
    shift 2
  else
    shift
  fi
done
printf '#!/usr/bin/env bash\nexit 0\n' > "$destination"
printf '%s\n' "$destination" >> "$MOCK_CURL_LOG"
MOCK
chmod +x "$TEST_DIR/bin/gh" "$TEST_DIR/bin/git" "$TEST_DIR/bin/curl"
export HOME="$TEST_DIR/home"
export PATH="$TEST_DIR/bin:$PATH"
export MOCK_GH_LOG="$TEST_DIR/gh.log"
export MOCK_CURL_LOG="$TEST_DIR/curl.log"
: > "$MOCK_GH_LOG"
: > "$MOCK_CURL_LOG"

assert_contains() {
  if [[ "$1" != *"$2"* ]]; then
    printf 'Expected output to contain: %s\nActual output:\n%s\n' "$2" "$1" >&2
    exit 1
  fi
}

help_output=$("$ROOT_DIR/bin/gh-wipe.sh" help)
assert_contains "$help_output" 'gh-wipe update'
assert_contains "$help_output" '--no-cache-refresh'

output=$(printf '2\n0\n0\n' | "$ROOT_DIR/bin/gh-wipe.sh")
assert_contains "$output" '[ORG] Team'
assert_contains "$output" 'Repositories in'
assert_contains "$output" 'FadingBlade/team-repo'
grep -q '^repo list Team$' "$MOCK_GH_LOG"

: > "$MOCK_GH_LOG"
output=$(printf '0\n' | "$ROOT_DIR/bin/gh-wipe.sh" --org Team)
assert_contains "$output" 'FadingBlade/team-repo'
if [[ "$output" == *'[ORG] Team'* ]]; then
  echo "--org should open that organization's repository list directly." >&2
  exit 1
fi

: > "$MOCK_GH_LOG"
output=$(printf '2\nnot-the-repo\n' | "$ROOT_DIR/bin/gh-wipe.sh" --all --keep-refs)
assert_contains "$output" 'FadingBlade/team-repo'
assert_contains "$output" 'Confirmation did not match'

MOCK_ORG_FAIL=1
export MOCK_ORG_FAIL
output=$(printf '0\n' | "$ROOT_DIR/bin/gh-wipe.sh" 2>&1)
assert_contains "$output" "gh auth refresh -s read:org"
assert_contains "$output" 'FadingBlade/personal-repo'

mkdir -p "$TEST_DIR/install"
cp "$ROOT_DIR/bin/gh-wipe.sh" "$TEST_DIR/install/gh-wipe.sh"
ln -s "$TEST_DIR/install/gh-wipe.sh" "$TEST_DIR/install/gh-wipe"
export PATH="$TEST_DIR/install:$PATH"
output=$(gh-wipe update)
assert_contains "$output" 'BladeWiper updated'
grep -q "^$TEST_DIR/install/gh-wipe.sh$" "$MOCK_CURL_LOG"

cp "$ROOT_DIR/bin/gh-wipe.sh" "$TEST_DIR/install/gh-wipe.sh"
output=$(gh-wipe uninstall)
assert_contains "$output" 'BladeWiper uninstalled'
if [[ -e "$TEST_DIR/install/gh-wipe" || -e "$TEST_DIR/install/gh-wipe.sh" ]]; then
  echo "Uninstall should remove the active installation." >&2
  exit 1
fi

echo "Organization picker tests passed."
