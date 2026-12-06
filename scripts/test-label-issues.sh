#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin"
export CALLS="$WORK/calls"
cat > "$WORK/bin/gh" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$*" == "api repos/test/repo/issues/42" ]]; then
  cat "$LIVE_ISSUE"
elif [[ "$*" == api\ repos/test/repo/issues/42/labels* ]]; then
  printf '%s\n' "$*" >> "$CALLS"
  if [[ "${DELETE_GONE:-}" == 1 && "$*" == *DELETE ]]; then
    printf '{"labels":[]}' > "$LIVE_ISSUE"
    exit 1
  fi
else
  echo "Unexpected gh invocation: $*" >&2
  exit 1
fi
FAKE
chmod +x "$WORK/bin/gh"
export LIVE_ISSUE="$WORK/live.json"
export PATH="$WORK/bin:$PATH" GITHUB_REPOSITORY=test/repo DEFAULT_BRANCH=main
run_case() {
  local action=$1 author=$2 labels=$3 added=$4 expected=$5
  : > "$CALLS"
  jq -n --arg action "$action" --arg author "$author" --argjson labels "$labels" --arg added "$added" \
    '{action:$action, label:{name:$added}, issue:{number:42,author_association:$author,labels:($labels|map({name:.})),title:"$(touch SHOULD_NOT_EXIST); `id`"}}' > "$WORK/event.json"
  jq --argjson labels "${LIVE_LABELS:-$labels}" '.issue | .labels = ($labels | map({name:.}))' "$WORK/event.json" > "$LIVE_ISSUE"
  (cd "$WORK"; GITHUB_EVENT_PATH="$WORK/event.json" bash "$ROOT/scripts/label-issues.sh")
  [[ ! -e "$WORK/SHOULD_NOT_EXIST" ]] || { echo "FAIL: title executed"; exit 1; }
  [[ "$(cat "$CALLS")" == "$expected" ]] || { echo "FAIL: $action $author $labels"; cat "$CALLS"; exit 1; }
}
run_case opened OWNER '[]' '' 'api repos/test/repo/issues/42/labels --method POST -f labels[]=needs-triage'
echo 'PASS trusted opened without labels'

run_case opened OWNER '["ready-for-agent"]' '' ''
run_case opened OWNER '["planning"]' '' ''
run_case opened OWNER '["backlog"]' '' ''
run_case labeled OWNER '["backlog","needs-triage"]' backlog 'api repos/test/repo/issues/42/labels/needs-triage --method DELETE'
run_case labeled NONE '["backlog","needs-triage"]' backlog ''
run_case opened NONE '[]' '' ''
run_case labeled OWNER '["needs-triage","ready-for-agent"]' ready-for-agent 'api repos/test/repo/issues/42/labels/needs-triage --method DELETE'
run_case labeled NONE '["needs-triage","ready-for-agent"]' ready-for-agent ''
for label in needs-triage in-progress research wontfix; do
  run_case opened OWNER "[\"$label\"]" '' ''
done
run_case labeled OWNER '["needs-triage"]' enhancement ''
run_case labeled OWNER '["ready-for-agent"]' ready-for-agent ''
echo 'PASS exclusions, untrusted authors, label transitions, shell-metacharacter title'

LIVE_LABELS='["ready-for-agent"]' run_case opened OWNER '[]' '' ''
LIVE_LABELS='["planning"]' run_case opened OWNER '[]' '' ''
LIVE_LABELS='["ready-for-agent","needs-triage"]' run_case labeled OWNER '["ready-for-agent"]' ready-for-agent 'api repos/test/repo/issues/42/labels/needs-triage --method DELETE'
echo 'PASS live labels override stale event snapshots'

DELETE_GONE=1 run_case labeled OWNER '["ready-for-agent","needs-triage"]' ready-for-agent 'api repos/test/repo/issues/42/labels/needs-triage --method DELETE'
echo 'PASS concurrent label removal is idempotent'

run_case labeled OWNER '["ready-for-agent","needs-triage","enhancement"]' enhancement 'api repos/test/repo/issues/42/labels/needs-triage --method DELETE'
echo 'PASS surviving label events reconcile'

run_case opened COLLABORATOR '[]' '' 'api repos/test/repo/issues/42/labels --method POST -f labels[]=needs-triage'
run_case opened MEMBER '[]' '' 'api repos/test/repo/issues/42/labels --method POST -f labels[]=needs-triage'
run_case opened CONTRIBUTOR '[]' '' ''
jq 'del(.issue.author_association)' "$WORK/event.json" > "$WORK/no-association.json"
: > "$CALLS"
GITHUB_EVENT_PATH="$WORK/no-association.json" bash "$ROOT/scripts/label-issues.sh"
[[ ! -s "$CALLS" ]] || { echo 'FAIL: event without author_association mutated labels'; exit 1; }
echo 'PASS trust by author_association; a missing association labels nothing'
