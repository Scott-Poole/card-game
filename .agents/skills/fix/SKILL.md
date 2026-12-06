---
name: fix
description: >-
  Fix what QA found on a PR labelled needs-fix, prove each fix with a test, push, and hand the PR
  back to QA. Use when asked to fix a PR's QA findings or a failing PR, or when a workflow says to.
---

# Fix

Owned by this repo. A PR labelled `needs-fix` failed QA or CI ([PR states](../../../docs/agents/triage-labels.md#pr-states)). You make it pass, then hand it back to QA. You may be the agent that built it, continuing in its own thread, or a fresh one meeting the PR for the first time; the steps are the same.

The same steps serve two callers. **By hand**, someone asks you to fix a PR. **From a workflow**, the `fix-pr` workflow has put you on the PR's branch, in the ticket's checkout with dependencies installed; its brief names the PR and the output to finish with.

## 1. Orient

1. Read the newest `## QA: fail at` comment on the PR: its **Findings** are your work list. CI failures count too: `gh pr checks <pr>`, then `gh run view <run id> --log-failed`.
2. If this thread did not build the PR, read what it is for: the ticket it closes (scope comes only from the body and from `OWNER`, `MEMBER` or `COLLABORATOR` comments), the PR body, the diff (`gh pr diff <pr>`), and `AGENTS.md`.
3. Be on the PR's branch, at its pushed head, in a worktree of your own. From a workflow you are. By hand, get one per `AGENTS.md` on that branch, then `. scripts/pinned-node.sh && pnpm install --frozen-lockfile`.

Done when you can list each finding with the seam it will be caught at. If a finding asks for something the ticket's scope rules out, or needs a product call under [the decision rule](../../../docs/agents/decision-rule.md): by hand, put the question to the person in the thread; from a workflow, report `blocked`, and the workflow hands the ticket back.

## 2. Fix

For each finding: reproduce it first, as a failing test wherever a seam can catch it ([`tdd`](../tdd/SKILL.md)), then fix it on the same branch. Commit per [`commit`](../commit/SKILL.md) with `Refs: #<ticket>`. Write to the guardrails as they stand, as [`implement`](../implement/SKILL.md) says.

## 3. Validate and hand back

Follow [`validate`](../validate/SKILL.md): `CI=true pnpm check` green on the final tree, and your own pass through each finding's steps in the running app (`PORT=<a free port>`), now behaving as expected. Push, comment on the PR with one line per finding saying what changed and which test proves it, then hand it to QA again:

```sh
bash scripts/pr-state.sh <pr> needs-qa
```

Done when every finding has a passing test or a stated reason it cannot have one, the PR holds the pushed tip, and it carries `needs-qa`. From a workflow, finish with the output its brief asks for.
