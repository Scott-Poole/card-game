// Lists the tickets nightly triage settles, oldest first. A ticket with a trusted `## Needs you`
// waits on Scott and belongs to the t3-workflows `triage` dispatcher, so it is never listed here.
import { execFileSync } from "node:child_process";

const REPO = "repos/Scott-Poole/card-game";
const TRUSTED = ["OWNER", "MEMBER", "COLLABORATOR"];
const STATE_LABELS = [
  "ready-for-agent",
  "backlog",
  "grilling",
  "in-progress",
  "planning",
  "research",
  "wontfix",
];

if (process.argv.length > 2) throw new Error("Usage: triage-finder.mjs");

const list = (path) => {
  const out = execFileSync(
    "gh",
    ["api", "--paginate", "--jq", ".[] | @json", path],
    { encoding: "utf8" },
  ).trim();
  return out ? out.split("\n").map((line) => JSON.parse(line)) : [];
};
const has = (issue, name) => issue.labels.some((label) => label.name === name);
const trusted = (item) => TRUSTED.includes(item.author_association);

const output = [];
for (const issue of list(`${REPO}/issues?state=open&per_page=100`)
  .filter((issue) => !issue.pull_request && trusted(issue))
  .sort(
    (a, b) => a.created_at.localeCompare(b.created_at) || a.number - b.number,
  )) {
  if (has(issue, "backlog") || has(issue, "grilling")) continue;
  if (
    !has(issue, "needs-triage") &&
    STATE_LABELS.some((name) => has(issue, name))
  )
    continue;
  const waitsOnScott = list(
    `${REPO}/issues/${issue.number}/comments?per_page=100`,
  ).some(
    (comment) => trusted(comment) && comment.body?.startsWith("## Needs you"),
  );
  if (!waitsOnScott) output.push(`TRIAGE ${issue.number}`);
}
if (output.length) process.stdout.write(`${output.join("\n")}\n`);
