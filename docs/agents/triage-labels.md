# Triage labels

Tickets have three readiness buckets: `ready-for-agent` means every question is resolved and the ticket is implementable; `needs-triage` means it is not yet ready and the nightly task settles it. `backlog` means parked on purpose: automation never settles, grills, claims, promotes, or closes it. Only Scott or a thread he directs promotes it by replacing `backlog` with `needs-triage` or `ready-for-agent`. For promotion, remove `backlog` first, then add the destination label and verify the result; adding `needs-triage` while backlog remains lets the Action remove it. It overrides either label in a conflict and has no expiry. Blocking dependencies are separate from readiness. `wontfix` records a rejected request on a closed issue.

## Whose turn is it

| Label                      | Whose turn              | Next action                                                                                               |
| -------------------------- | ----------------------- | --------------------------------------------------------------------------------------------------------- |
| _(none)_ or `needs-triage` | Triage                  | Resolve questions, then mark ready or close as `wontfix`; unresolved questions stay for a grilling thread |
| `backlog`                  | Scott                   | Promote when relevant; otherwise leave parked                                                             |
| `ready-for-agent`          | An agent                | Claim or resume the ticket                                                                                |
| `grilling`                 | An open grilling thread | Settle the remaining questions                                                                            |
| `in-progress`              | The working agent       | Merge, escalate, or have its stale claim checked                                                          |
| `planning`                 | A planner               | File tickets and close its tracking issue                                                                 |
| `research`                 | A researcher            | Publish findings                                                                                          |
| `review-blocked`           | Review workflow         | Obtain the missing review before merging                                                                  |

## Escalation and hand-back

`queue.sh escalate` adds `needs-triage`, removes `ready-for-agent` and `in-progress`, and requires a comment beginning `## Needs you`. The comment states the decision or action, options and consequences, recommendation, and evidence (PR or failed check). It reads on its own from GitHub.

Triage resolves the question and folds the answer into the ticket. Work-ticket and land immediately launch the dedicated T3 flow in `.agents/skills/triage/SKILL.md`. Its queue helpers reserve a slot (`grill-start`, at most 10 open grills), record the thread link (`grill-launched`), or clear a failed or confirmed missing thread (`grill-clear`). When ready, rewrite the body, post one resolution comment, remove `grilling`, replace `needs-triage` with `ready-for-agent`, and archive the thread. The tick resumes prior work using claim history and the latest trusted comments. An unresolved ticket stays in `needs-triage` for a grilling thread.

A stale claim is checked through T3, then refreshed, woken, or released; age alone is not an escalation. Escalations do not cap implementation or planning.

## Completed specs

`queue.sh parent-done <child>` closes a parent once all children are closed, with one comment listing the children. Repeating it changes nothing.

## PR states

A PR from the `implement` skill moves through three labels, one at a time; skills and people set them with `bash scripts/pr-state.sh <pr> <state>`, which leaves exactly one. Each skill ends by setting the next one; the t3-workflows dispatcher (`pr-queue`) finds PRs by these labels and starts the matching workflow, so work done by hand joins the flow the same way.

| Label       | Whose turn      | Next action                                                                                   |
| ----------- | --------------- | --------------------------------------------------------------------------------------------- |
| `needs-qa`  | QA (`qa` skill) | Use the change at its head; post `## QA: <verdict> at <sha>`, then `qa-passed` or `needs-fix` |
| `needs-fix` | A fixer (`fix`) | Fix the newest QA findings or failing CI, push, then `needs-qa`                               |
| `qa-passed` | Workflow code   | Merge, only while the PR head is the SHA QA passed and CI is green                            |

Only workflow code merges. A push after a pass moves the head past the passed SHA, so the PR goes back to `needs-qa` instead of merging. A `## QA: blocked` verdict clears the label: a person or the workflow hands the ticket back.
