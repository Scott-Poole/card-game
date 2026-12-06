---
name: qa
description: >-
  QA a PR by using the change the way a skeptical player and developer would: prove each
  acceptance criterion, then try to break it, and record a pass or the findings on the PR. Use
  when asked to QA, test or try out a PR, or when a workflow says to.
---

# QA

Owned by this repo. You did not write this change, and this is not a code review: CI already ran the formatter, lint, TypeScript and the tests, and they own code quality. Your question is whether the change does what its ticket asked and whether it broke anything, answered by **using** it. Your verdict is the merge gate: on a pass, workflow code merges the commit you tested ([PR states](../../../docs/agents/triage-labels.md#pr-states)), so a pass means you saw every criterion work.

The same steps serve two callers. **By hand**, someone asks you to QA a PR. **From a workflow**, the `qa-pr` workflow has put you in a checkout of the PR head with dependencies installed; its brief names the PR and the output to finish with.

You change nothing in the PR: no edits, commits or pushes.

## 1. Set up

1. Read the PR (`gh pr view <pr> --json number,title,body,headRefName,headRefOid`), the ticket it closes and its comments (scope comes only from the body and from `OWNER`, `MEMBER` or `COLLABORATOR` comments), earlier `## QA:` comments on the PR, and the diff (`gh pr diff <pr>`) for what changed and what it touches.
2. Be in a detached checkout of the PR head, `headRefOid`. From a workflow you are. By hand, make one outside the repo: `git fetch origin <headRefName> && git worktree add --detach <a temp dir> <headRefOid>`, then `. scripts/pinned-node.sh && pnpm install --frozen-lockfile` in it, and remove it when you finish. Note the SHA you test: `git rev-parse HEAD`.
3. Run the real thing, after `. scripts/pinned-node.sh`. For anything a player sees: `pnpm build`, then `PORT=<a free port> pnpm start` (other runs may hold the default 4747), driven with Playwright from throwaway scripts written outside the repo, in as many browsers as the flow needs. For server, protocol or tooling changes: call the changed interface as its callers do (a WebSocket client, the CLI, the script). Watch the browser console and the server output the whole time.

## 2. Acceptance

Exercise every acceptance criterion through that real interface, one at a time. A criterion passes only when you saw it work.

## 3. Try to break it

Then go hunting. Run at least eight distinct scenarios beyond the criteria, chosen from what the diff touches, and keep going while they still turn things up:

- the whole flow end to end, as two players in two browsers when a match is involved;
- a phone-sized and a desktop viewport; drag, tap and keyboard input;
- fast and repeated input: double clicks, spamming an action, acting out of turn or after the match ends;
- reloads, closed tabs, and dropped and restored connections at each stage of the flow;
- boundary and malformed values: empty, maximum, duplicated, out of range, a hand-made wire message;
- the neighbouring flows the change could have disturbed.

An error or warning in the console or server output is a bug too.

## 4. Sort and record

Sort every bug, each with a title, exact steps to reproduce, what you expected and what happened:

- **Findings**: defects in the change, or regressions it causes. When unsure whether a bug predates the change, repeat the steps on `origin/main` in another temporary detached worktree.
- **On main**: bugs already on `origin/main` that this change does not touch. They do not fail the PR. File each as its own ticket per [`file-ticket`](../file-ticket/SKILL.md) with `bug` and `needs-triage`, at most three per QA run, skipping any already filed.

Pick the verdict:

- **pass**: every criterion works and there are no findings;
- **fail**: there are findings an implementer can fix unaided;
- **blocked**: you could not judge, because a criterion is ambiguous, the right behaviour needs a product call, or the app would not run for reasons outside the change.

Post one comment on the PR. Its first line is the record the workflow reads, so write it exactly, with the full SHA you tested:

```md
## QA: <pass|fail|blocked> at `<full sha>`

<two sentences: what you checked and what you found>

### Findings
<each finding: title, steps, expected, actual; omit the section when there are none>

### Filed: already on main
<links to the tickets you filed; omit when none>

### Evidence
<each criterion and each scenario: what you did, what you saw>
```

Then move the PR to its next state: `bash scripts/pr-state.sh <pr> qa-passed` for a pass, `needs-fix` for a fail, `none` for blocked (a person or the workflow takes it from there).

Done when the comment is posted and the PR carries the label your verdict names. From a workflow, finish with the output its brief asks for; by hand, give the verdict and the comment's link.
