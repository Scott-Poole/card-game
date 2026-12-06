#!/usr/bin/env bash
# Issue-event adapter: only issues opened by the repo's owner, members or collaborators are labelled.
set -euo pipefail
jq -e '.issue.author_association | IN("OWNER", "MEMBER", "COLLABORATOR")' "$GITHUB_EVENT_PATH" >/dev/null || exit 0
number=$(jq -er '.issue.number | select(type == "number")' "$GITHUB_EVENT_PATH")
issue=$(gh api "repos/$GITHUB_REPOSITORY/issues/$number")
action=$(jq -r '.action' "$GITHUB_EVENT_PATH")
if [[ "$action" == opened ]]; then
  if jq -e '[.labels[].name | select(. == "backlog" or . == "ready-for-agent" or . == "needs-triage" or . == "in-progress" or . == "planning" or . == "research" or . == "wontfix")] | length == 0' <<< "$issue" >/dev/null; then
    gh api "repos/$GITHUB_REPOSITORY/issues/$number/labels" --method POST -f 'labels[]=needs-triage'
  fi
elif [[ "$action" == labeled ]]; then
  if jq -e 'any(.labels[]; .name == "ready-for-agent" or .name == "backlog")' <<< "$issue" >/dev/null; then
    if jq -e 'any(.labels[]; .name == "needs-triage")' <<< "$issue" >/dev/null; then
      if ! gh api "repos/$GITHUB_REPOSITORY/issues/$number/labels/needs-triage" --method DELETE; then
        # Another actor may have removed it after the read. Propagate other errors.
        current=$(gh api "repos/$GITHUB_REPOSITORY/issues/$number")
        jq -e 'all(.labels[]; .name != "needs-triage")' <<< "$current" >/dev/null
      fi
    fi
  fi
fi
