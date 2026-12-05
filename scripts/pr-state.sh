#!/usr/bin/env bash
# Moves a PR to one QA state, the labels the workflow skills hand off by
# (docs/agents/triage-labels.md#pr-states):
#   bash scripts/pr-state.sh <pr number> needs-qa|needs-fix|qa-passed|none
# Adds the new label first, then removes the others, so a PR is never left with no state between
# the two writes. Uses REST: `gh pr edit` fails in this repo on a Projects (classic) error.
set -euo pipefail
states=(needs-qa needs-fix qa-passed)
pr=${1:-}
state=${2:-}
if [[ ! "$pr" =~ ^[0-9]+$ ]] || [[ ! " ${states[*]} none " == *" $state "* ]]; then
  echo "usage: pr-state.sh <pr number> needs-qa|needs-fix|qa-passed|none" >&2
  exit 2
fi
labels="repos/{owner}/{repo}/issues/$pr/labels"
if [[ "$state" != none ]]; then
  gh api -X POST "$labels" -f "labels[]=$state" --silent
fi
for other in "${states[@]}"; do
  [[ "$other" == "$state" ]] && continue
  # A label the PR does not carry is a 404: already removed.
  if ! out=$(gh api -X DELETE "$labels/$other" --silent 2>&1); then
    grep -qE '404|Label does not exist' <<< "$out" || { echo "$out" >&2; exit 1; }
  fi
done
echo "#$pr: $state"
