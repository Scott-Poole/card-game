# card-game

An original lane-based, simultaneous-turn strategy card game for the browser, served by an authoritative TypeScript game server over uWebSockets.js. Mechanics follow the lane-battler genre (lanes, simultaneous reveal, an energy curve, location effects); the content is ours. Cards are figures from Greek and Roman myth. Every card, location, name, ability, and visual is invented fresh, never carried over from an existing game.

The repo is equally a testbed for Scott's agent workflow: how work is planned, routed across models, verified, and improved. When a process step goes badly, fixing the process (a skill, a lint rule, a check) is in scope.

## Current state

One pnpm-managed ESM TypeScript package. Source areas: `src/rules` (shared constants, staging legality and lane totals; imports nothing), `src/engine` (match resolution, roster validation, seeded per-lane locations with effects, and off-board zones), `src/protocol` (wire messages and decoders), `src/server` (authoritative WebSocket host), and `src/client` (browser UI). Lint keeps engine and protocol independent of each other and server/client, restricts both to local imports, and forbids server↔client imports; only client may import styled-system.

The React client routes Home/Waiting/Match/Result screens, manages session state with Redux Toolkit, styles with Panda CSS, supports drag/tap/keyboard card play, animates with Motion, and has Storybook stories. The roster includes on-reveal abilities: self boosts, ally boosts, enemy weakening and destruction, with effects shown during reveal playback. The board shows each lane's location and effect, and the player-info sheet opens destroyed, discarded and banished zones. A finished match keeps the board on screen; its Result panel shows the winner, lanes won, each side's total power, and a Play again button back to Home, and a Playwright test drives that whole flow with two phone-sized browsers. The server draws decks from the authored roster (two cards per cost, 1 to 6), and a disconnect during planning ends the match as a forfeit. On the server, `join` from a player whose match has ended frees that seat so they can queue again. For player integrations and shared rule knowledge, read [ADR-0001: every player uses the protocol view](docs/adr/0001-players-use-the-protocol-view.md).

Node 26.13.1 is the current LTS; uWebSockets.js v20.71.0 ships the Node 26 ABI 147 binary. Versions are pinned in `.nvmrc` and `package.json`.

## Commands

- `pnpm check`: the full local gate, run with `CI=true` for parity with GitHub. It covers static checks, unit tests, regression suites for the repo's own scripts and skills, the Storybook and production builds, and Chromium browser tests. `scripts/gates.mjs` holds the exact ordered list.
- Agent shells may default to another Node; run `. scripts/pinned-node.sh` first to put the pinned one on `PATH`.
- `pnpm install --frozen-lockfile` installs Husky hooks. Commits format staged files; pushes run the full check; run `pnpm check` before pushing too. GitHub repeats the same gate as independent verification.
- `pnpm fix`: format and lint auto-fix.
- Tests live beside source in `src/`; Vitest config has its own tooling typecheck. ESLint configuration is executed by the lint gate and is not typechecked.
- `pnpm dev`: Vite HMR and Node server watch mode, with a WebSocket proxy.
- `pnpm build`: build the React client into `dist`.
- `pnpm start`: serve `dist` and `/ws` together (`PORT` defaults to 4747).
- Agents can drive the running app with Playwright to verify UI work. `pnpm test:browser` tests the production build on a free port.
- `pnpm storybook`: run the component story explorer; `pnpm build-storybook`: build it for static hosting.
- Each gate has its own script in `package.json`.

## Working rules

- **Worktrees**: Scott's primary checkout (`/home/spoole/Projects/card-game`) is his to run, and it may sit many commits behind `origin/main`. To see what is on `main`, run the `read-main` skill's script and read the path it prints (a read-only view; write elsewhere); a read-only agent needs no worktree of its own or `pnpm install`. No agent edits files in the primary checkout, switches its branch, or runs `pnpm install` there; `git fetch` is fine. An interactive T3 thread that will edit files calls `t3_worktree_handoff` first, before any branch, edit or install. Subagents and delegated children that edit files get their own worktree (`isolation: "worktree"`, or `workspaceStrategy` on `t3_thread_launch`). T3 worktrees live under `~/.t3/worktrees/card-game/`; each needs its own `pnpm install --frozen-lockfile`. An unattended thread or a parent with delegated children removes its worktree once its work is done (PR merged, or abandoned), as the last command of its turn since the shell's directory goes with it: confirm `git status --porcelain` is empty, then `git worktree remove "$PWD"`. Interactive threads keep theirs until Scott says it is done. The t3-workflows workflows make and remove their own checkouts. To sweep leftovers by hand, `bash scripts/worktrees.sh report` lists finished `ticket/`, `plan/` and `pr-` worktrees, `remove <path>...` removes the ones you have confirmed no live thread owns, and `prune-branches` deletes local branches proven merged; it retains checked-out branches.
- **Branch and PR**: every change lands on `main` through a PR. Use `gh` for all GitHub work. `gh pr edit` fails here with a "Projects (classic) is being deprecated" GraphQL error; edit PRs through REST instead: `gh api -X PATCH repos/Scott-Poole/card-game/pulls/<n> -F body=@<file>`. Pass long text to `gh`/`git` by file (`--body-file`, `-F`).
- **Landing**: every PR, from a workflow or an interactive thread, ends the way the `implement` skill's does: `validate` passes, the PR is open and ready, and it carries `needs-qa` (`bash scripts/pr-state.sh <pr> needs-qa`). From there the t3-workflows workflows QA it, send it to `fix` when QA finds something, and merge it ([PR states](docs/agents/triage-labels.md#pr-states)). Nobody reviews code: CI's guardrails (formatter, lint, TypeScript, tests) carry code quality, and QA carries correctness. Agents never merge by hand; only workflow code merges, and only the commit QA passed. History on `main` is linear: GitHub enforces PR-only, squash-merge-only (one commit per PR, titled with the PR title), no force push. Size PRs as one logical change, and write the PR title as a conventional commit.
- **Nightly triage**: the nightly T3 task settles trusted `needs-triage` tickets and posts a `## Needs you` comment for anything that needs Scott; the `triage` workflow opens the grill. See [nightly triage](docs/agents/nightly-triage.md).
- **Process review**: a weekly scheduled thread runs the `process-review` skill (`collect.mjs` over past T3 threads and transcripts), files one `research` issue and at most three follow-up tickets, and never edits skills; see [process review](docs/agents/process-review.md).
- **Ticket automation**: durable T3 workflows in the separate t3-workflows repo (`~/.t3/workflows`, its README) run the flow. The `implement` dispatcher claims unblocked `ready-for-agent` tickets and starts `implement-ticket` for each; `pr-queue` routes PRs by label to `qa-pr`, `fix-pr` and `merge-pr`; `triage` opens grills for tickets with a trusted `## Needs you`. Each agent step runs one of this repo's skills (`implement`, `qa`, `fix`, `triage`). `ready-for-agent` means "an agent may take this unattended": leave it off a ticket, or assign it to someone, to hold it back. Caps, schedules and the off switch live in t3-workflows. Planning has no workflow yet; refill the queue by hand with the `plan` skill.
- **Records**: when writing status, findings, run records, or resolutions, follow [Where records live](docs/agents/issue-tracker.md#where-records-live).
- **Commits**: conventional commits, per the `commit` skill.
- **Validation**: follow .agents/skills/validate/SKILL.md before opening or updating a PR: full local checks and direct interaction with changed behavior, including browser testing for UI changes.
- **Prove it works**: claim done only with command output (tests, typecheck, lint, `git diff --stat`). A subagent's report is a claim, not evidence.
- **Delegation**: before spawning any subagent or handing work to another model, load the `delegate` skill. It picks the model with the t3-workflows picker and covers launching, briefing and verifying the child.

## Skills

- `.agents/skills/` is the one skill directory; `.claude/skills` symlinks to it, so Claude Code, Codex, and OpenCode share the same set.
- `skills-lock.json` lists skills tracked from upstream (refresh with `npx skills update`). Once we tailor a skill, we remove it from the lock and it's ours.
- The ticket flow is the workflow skills `implement` → `qa` → `fix`, plus `file-ticket` and `triage`: each works by hand or from a t3-workflows workflow, and ends by setting the label the next step looks for. `delegate` hands work to other models.

## Agent skills

### Issue tracker

GitHub Issues on `Scott-Poole/card-game` via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Three readiness buckets (`needs-triage`, `ready-for-agent`, `backlog`) plus `wontfix`. `backlog` is parked on purpose: automation never touches it, and only Scott or a thread he directs promotes it. See `docs/agents/triage-labels.md` for the full table.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the root, created lazily. See `docs/agents/domain.md`.
