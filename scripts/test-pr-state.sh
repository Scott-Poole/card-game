#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin"
export CALLS="$WORK/calls"
cat > "$WORK/bin/gh" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$CALLS"
if [[ "$*" == *DELETE*"${MISSING:-none}"* ]]; then echo "gh: Label does not exist (HTTP 404)" >&2; exit 1; fi
if [[ "$*" == *DELETE*"${BROKEN:-none}"* ]]; then echo "gh: HTTP 500" >&2; exit 1; fi
FAKE
chmod +x "$WORK/bin/gh"
export PATH="$WORK/bin:$PATH"
L='repos/{owner}/{repo}/issues/7/labels'
expect() {
  [[ "$(cat "$CALLS")" == "$1" ]] || { echo "FAIL: $2"; cat "$CALLS"; exit 1; }
  echo "PASS $2"
}

: > "$CALLS"
MISSING=needs-fix bash "$ROOT/scripts/pr-state.sh" 7 qa-passed > /dev/null
expect "api -X POST $L -f labels[]=qa-passed --silent
api -X DELETE $L/needs-qa --silent
api -X DELETE $L/needs-fix --silent" 'adds the state first, then removes the others, tolerating absent labels'

: > "$CALLS"
bash "$ROOT/scripts/pr-state.sh" 7 none > /dev/null
expect "api -X DELETE $L/needs-qa --silent
api -X DELETE $L/needs-fix --silent
api -X DELETE $L/qa-passed --silent" 'none clears every state'

: > "$CALLS"
if BROKEN=needs-qa bash "$ROOT/scripts/pr-state.sh" 7 needs-fix 2> /dev/null; then echo "FAIL: a real error passed"; exit 1; fi
echo 'PASS a failure other than an absent label fails the script'

for bad in "x needs-qa" "7 merged" "7"; do
  : > "$CALLS"
  # shellcheck disable=SC2086
  if bash "$ROOT/scripts/pr-state.sh" $bad 2> /dev/null; then echo "FAIL: accepted '$bad'"; exit 1; fi
  [[ ! -s "$CALLS" ]] || { echo "FAIL: '$bad' called gh"; exit 1; }
done
echo 'PASS bad arguments are refused before any call'
