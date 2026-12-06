# Triage labels

Tickets have three readiness buckets: `ready-for-agent` means every question is resolved and the ticket is implementable; `needs-triage` means it is not yet ready and the nightly task settles it. `backlog` means parked on purpose: automation never settles, grills, claims, promotes, or closes it. Only Scott or a thread he directs promotes it by replacing `backlog` with `needs-triage` or `ready-for-agent`. For promotion, remove `backlog` first, then add the destination label and verify the result; adding `needs-triage` while backlog remains lets the Action remove it. It overrides either label in a conflict and has no expiry. Blocking dependencies are separate from readiness. `wontfix` records a rejected request on a closed issue.

## Whose turn is it

| Label                      | Whose turn              | Next action                                                                                               |
| -------------------------- | ----------------------- | --------------------------------------------------------------------------------------------------------- |
| _(none)_ or `needs-triage` | Triage                  | Resolve questions, then mark ready or close as `wontfix`; unresolved questions stay for a grilling thread |
| `backlog`                  | Scott                   | Promote when relevant; otherwise leave parked                                                             |
| `ready-for-agent`          | An agent                | The `implement` workflow claims or resumes the ticket                                                     |
| `grilling`                 | An open grilling thread | Settle the remaining questions; set by the `triage-ticket` workflow                                       |
| `in-progress`              | The working agent       | Open a PR for QA, or hand the ticket back                                                                 |
| `research`                 | A researcher            | Publish findings                                                                                          |

## Escalation and hand-back

A ticket goes back to triage with `needs-triage` (removing `ready-for-agent` and `in-progress`) and a comment beginning `## Needs you`. The comment states the decision or action, options and consequences, recommendation, and evidence (PR or failed check). It reads on its own from GitHub. A workflow run that cannot go on does this itself (t3-workflows `handBack`); a person or skill does it by hand.

The t3-workflows `triage-ticket` workflow then opens the grill: it checks the ticket (open, `needs-triage`, trusted author, no grill yet, under 10 open grills), adds `grilling`, and starts a `Triage #<n>` T3 thread running the [`triage`](../../.agents/skills/triage/SKILL.md) skill. `handBack` starts it directly; the `triage` dispatcher catches any other ticket with a trusted `## Needs you` and no grill. The skill rewrites the body, posts one resolution comment, removes `grilling`, replaces `needs-triage` with `ready-for-agent`, and archives the thread; the workflow run also removes `grilling` when it ends. The next `implement` run resumes prior work from the ticket's PR or branch. Nightly triage settles the `needs-triage` tickets that have no `## Needs you`, and posts one when a decision is Scott's.

## Completed specs

Close a parent once all its children are closed, with one comment listing the children.

## PR states

A PR from the `implement` skill moves through three labels, one at a time; skills and people set them with `bash scripts/pr-state.sh <pr> <state>`, which leaves exactly one. Each skill ends by setting the next one; the t3-workflows dispatcher (`pr-queue`) finds PRs by these labels and starts the matching workflow, so work done by hand joins the flow the same way.

| Label       | Whose turn      | Next action                                                                                   |
| ----------- | --------------- | --------------------------------------------------------------------------------------------- |
| `needs-qa`  | QA (`qa` skill) | Use the change at its head; post `## QA: <verdict> at <sha>`, then `qa-passed` or `needs-fix` |
| `needs-fix` | A fixer (`fix`) | Fix the newest QA findings or failing CI, push, then `needs-qa`                               |
| `qa-passed` | Workflow code   | Merge, only while the PR head is the SHA QA passed and CI is green                            |

Only workflow code merges. A push after a pass moves the head past the passed SHA, so the PR goes back to `needs-qa` instead of merging. A `## QA: blocked` verdict clears the label: a person or the workflow hands the ticket back.
