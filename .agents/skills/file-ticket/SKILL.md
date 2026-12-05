---
name: file-ticket
description: >-
  File one GitHub ticket, shaped and labelled so the workflows can pick it up: a feature or a
  reproduced bug, ready-for-agent when an agent can build it unaided, else needs-triage. Use when
  asked to file, open or write a ticket or issue, or when QA finds a bug on main.
---

# File ticket

Owned by this repo. One ticket, written so the next reader can act on it cold: an implementer when it is `ready-for-agent`, triage when it is `needs-triage` ([labels](../../../docs/agents/triage-labels.md)). The label is the hand-off: the `implement` dispatcher claims ready tickets that nothing blocks, oldest first. Breaking a whole plan or spec into many tickets is [`to-tickets`](../to-tickets/SKILL.md)' job; it slices, then each ticket still reads as below.

## 1. Check it is new

Search open and recently closed issues for the same behaviour: `gh issue list --state all --search "<key words>" --json number,title,state,labels`. When one already covers it, add what you know as a comment there instead, and stop.

## 2. Write it

**Title**: a conventional commit for the change that would close it, in the project's domain words (`GLOSSARY.md`): `fix(client): hand stays clickable after the match ends`, `feat(engine): location effects at reveal`.

**Body**, for a feature or change:

```md
## What to build

<the behaviour this makes work, from the player's or caller's side, not layer by layer>

## Acceptance criteria

- [ ] <each one provable by a command: `pnpm check`, a named test, a Playwright run>
```

For a bug, a reproduction comes first, and the first criterion is a failing test that catches it:

```md
## Bug

- Seen on: `origin/main` at `<sha>` (or the PR where it showed)
- Steps: <exact, numbered, from a fresh start>
- Expected: <what should happen>
- Actual: <what happens, with any console or server error verbatim>

## Acceptance criteria

- [ ] A test reproduces the bug and fails before the fix
- [ ] <the fixed behaviour, provable by a command>
```

Write file paths and code only where they encode a decision prose cannot; they go stale fast. Put a question that the [decision rule](../../../docs/agents/decision-rule.md) makes Scott's in the body, with the options and your recommendation, and settle every other question yourself.

**Edges**: a ticket that needs another first is blocked by it (`--blocked-by <n>`), and a ticket that is part of a spec is its sub-issue (`--parent <n>`), per [issue-tracker.md](../../../docs/agents/issue-tracker.md).

## 3. Label and file

- `ready-for-agent`: every criterion is provable, nothing in the body is open, and an agent can build it without asking anyone.
- `needs-triage`: anything else, including any bug you have not reproduced, and any ticket the caller asks to hold for triage (QA files bugs on main this way).
- Add `bug` to a bug.

```sh
gh issue create --title "<title>" --label <labels> --body-file <file> [--blocked-by <n>] [--parent <n>]
```

Done when `gh issue view <n> --json labels,body` shows the body and labels you meant. Give the caller the issue's URL.
