# Nightly triage

For the three readiness states and human-only backlog promotion, follow [triage labels](triage-labels.md).

The nightly T3 task runs at 02:00 local time with a fresh session. Its entry point
is [.agents/skills/triage/nightly.md](../../.agents/skills/triage/nightly.md).
It settles trusted-author `needs-triage` tickets oldest first, and for a decision
reserved for Scott posts a `## Needs you` comment instead of asking. It never opens
a grill: the t3-workflows `triage` dispatcher does that for every ticket with a
trusted `## Needs you`, so the two never launch the same grill. What reaches the
nightly run is what nothing else handles: bugs QA filed on `main`, process-review
tickets, tickets filed by hand.

The finder (`scripts/triage-finder.mjs`) uses paginated GitHub queries and trusts
authors by GitHub's `author_association` (OWNER, MEMBER or COLLABORATOR), the same
rule the workflows apply. It emits `TRIAGE <n>` for tickets that need triage, have
no `grilling` label and no trusted `## Needs you` comment. No ticket body scanning
happens in the script.

The scheduler API does not expose model or effort fields. The task prompt therefore
picks a model with the t3-workflows picker through delegate; the scheduled session
only orchestrates that run. Empty finder output ends before delegation.

To recreate the schedule, call `schedule_task` with `freshSession: true`,
`bindToCurrentThread: false`, and `schedule: {type: "fixed_time", timeOfDay: "02:00"}`.
Use this prompt:

> Run nightly ticket triage for Scott-Poole/card-game. Load read-main and use its
> landed read-only checkout. Run node scripts/triage-finder.mjs there first. Empty
> stdout ends with zero tickets settled after querying and reporting only the backlog
> count per nightly.md step 1. Otherwise load delegate and launch one shared,
> read-only general child on the `target` printed by
> `node ~/.t3/workflows/picker/pick.ts 6`, passed unchanged. Give it the checkout path
> and tell it to follow .agents/skills/triage/nightly.md exactly. Await its outcome
> and report failures; do not substitute another model. Do not edit the primary
> checkout.
