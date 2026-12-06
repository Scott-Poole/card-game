---
name: delegate
description: >-
  Hand work to a subagent or another model: pick the model, launch the child, write its brief, and
  verify what comes back. Use before spawning any subagent, delegating a task, running work in
  parallel, or choosing a model, provider, or effort level for a task.
---

# Delegate

Owned by this repo. How to hand work off. Other skills say "subagent", "child" or "a fresh agent"; this skill turns that into a launched model, a brief, and a checked result.

## 1. Pick the model

Rate the task 1-10 and ask the model picker (t3-workflows, outside this repo):

```sh
node ~/.t3/workflows/picker/pick.ts <rating>                 # any provider
node ~/.t3/workflows/picker/pick.ts <rating> --only claudeAgent   # a Claude subagent
node ~/.t3/workflows/picker/pick.ts <rating> --exclude codex      # a provider just refused for usage
```

It prints one model as JSON, the cheapest with usage left that the rating calls for, with a `target` ready for `delegate_task`. Ratings: 1-2 mechanical, 3-4 small and well specified, 5-6 an ordinary feature or fix, 7-8 cross-cutting or subtle, 9-10 the hardest work. When unsure between two, take the higher. `--scale` shows the whole ladder and the usage it read; `--help` the rest.

Take its pick and launch. When a launch refuses for usage on its first message, run the picker again with `--exclude <that provider>`; any other failure, retry once with a sharper brief, then one or two ratings higher.

## 2. Launch it

The launcher depends on **both** who you are and who the target is:

| You are | Target                                                                               | Tool                                                                             |
| ------- | ------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------- |
| Claude  | Claude model, no extra settings, read-only (an editing child needs its own worktree) | native `Agent` with `model: haiku \| sonnet \| opus`, `run_in_background: false` |
| anyone  | anything else (other provider, effort setting, separate checkout)                    | T3 `delegate_task`                                                               |

`delegate_task` notes:

- Call `orchestrator_capabilities` once per thread before the first `delegate_task`. Pass the picker's `target` unchanged; if it names a model or option the capabilities lack, report that and rerun the picker with `--exclude` that provider rather than substituting a model yourself.
- `isolation: "worktree"` for every child that edits files, whatever else is running: Scott's primary checkout is never an agent's workspace (see `AGENTS.md`), and `"shared"` means the parent's checkout. Only read-only children use `"shared"`, and a read-only child that must see current `main` gets the path from the [`read-main`](../read-main/SKILL.md) script, not the primary checkout. The parent removes each editing child's worktree once that child's work has merged or been discarded (`AGENTS.md`).
- Set `role` (`implementation`, `research`, `review`, `test`).

## 3. Write the brief

The child gets **only** the brief: no conversation, and non-Claude children get no `CLAUDE.md` hooks (they do read `AGENTS.md`). Include:

1. **Goal**: one sentence, in `GLOSSARY.md` vocabulary.
2. **Context pointers**: issue number, files, ADRs, prior commits. Point; don't paste.
3. **Scope**: files it may touch, and an explicit "leave everything else untouched" list when others are working nearby.
4. **Done when**: the exact command(s) that must pass (`pnpm test …`, `pnpm typecheck`, `pnpm lint`).
5. **Report back**: its checkout path, base SHA and head SHA (if it committed), the done-when output, and anything out of scope it noticed (noted, not fixed).

When a repo skill covers the work (`implement`, `qa`, `fix`, `research`, …), the brief can be one line naming it and its subject ("use the `qa` skill on PR #301"): the skill carries the rest.

## 4. Verify the artifact

Trust artifacts, never self-reports. Verify **in the child's checkout, over the child's range**:

- Committed work: `git -C <checkout> diff --stat <base>..<head>`, plus `git -C <checkout> status --short` for anything left uncommitted.
- Then run the done-when command yourself in that checkout, at that head.

Out-of-scope changes the child clearly made (inside its checkout) get reverted. Anything you can't attribute stays put: ask the user before touching it.
