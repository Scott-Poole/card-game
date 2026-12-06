import { mkdtempSync, writeFileSync, chmodSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { spawnSync } from "node:child_process";
import assert from "node:assert/strict";

const dir = mkdtempSync(join(tmpdir(), "triage-"));
try {
  // Fake gh: the issue list comes from $FIXTURE, each issue's comments from $FIXTURE.<n>.
  writeFileSync(
    join(dir, "gh"),
    `#!/bin/sh
[ "$1" = api ] && [ "$2" = --paginate ] && [ "$3" = --jq ] && [ "$4" = '.[] | @json' ] || exit 9
[ -z "$GH_FAIL" ] || exit 7
case "$5" in
  'repos/Scott-Poole/card-game/issues?state=open&per_page=100') cat "$FIXTURE" ;;
  repos/Scott-Poole/card-game/issues/*/comments?per_page=100)
    n=\${5#repos/Scott-Poole/card-game/issues/}; n=\${n%%/*}
    [ -z "$COMMENTS_FAIL" ] || exit 6
    [ ! -f "$FIXTURE.$n" ] || cat "$FIXTURE.$n" ;;
  *) exit 9 ;;
esac
`,
  );
  chmodSync(join(dir, "gh"), 0o755);
  const fixture = join(dir, "issues.json");
  const issue = (number, trust, labels, created_at, comments = []) => ({
    number,
    author_association: trust,
    labels: labels.map((name) => ({ name })),
    created_at,
    comments,
  });
  const comment = (trust, body) => ({ author_association: trust, body });
  const run = (issues, extraEnv = {}) => {
    writeFileSync(
      fixture,
      issues.map((issue) => JSON.stringify(issue)).join("\n"),
    );
    for (const { number, comments } of issues)
      writeFileSync(
        `${fixture}.${number}`,
        comments.map((c) => JSON.stringify(c)).join("\n"),
      );
    return spawnSync(process.execPath, [resolve("scripts/triage-finder.mjs")], {
      encoding: "utf8",
      env: {
        ...process.env,
        PATH: `${dir}:${process.env.PATH}`,
        FIXTURE: fixture,
        ...extraEnv,
      },
    });
  };

  assert.equal(
    run([
      issue(2, "NONE", ["needs-triage"], "2020-01-01"),
      issue(3, "CONTRIBUTOR", ["needs-triage"], "2020-01-01"),
      issue(1, "OWNER", ["needs-triage"], "2021-01-01"),
      issue(5, "COLLABORATOR", ["needs-triage"], "2022-01-01"),
    ]).stdout,
    "TRIAGE 1\nTRIAGE 5\n",
  );
  console.log("PASS trusted authors by author_association");

  for (const labels of [
    ["backlog"],
    ["backlog", "needs-triage"],
    ["grilling", "needs-triage"],
  ]) {
    const result = run([issue(10, "OWNER", labels, "2020-01-01")]);
    assert.equal(result.status, 0);
    assert.equal(result.stdout, "");
  }
  console.log("PASS backlog and grilling excluded even with needs-triage");

  assert.equal(
    run([issue(11, "OWNER", ["enhancement"], "2020-01-01")]).stdout,
    "TRIAGE 11\n",
  );
  for (const label of [
    "ready-for-agent",
    "in-progress",
    "planning",
    "research",
    "wontfix",
  ])
    assert.equal(run([issue(11, "OWNER", [label], "2020-01-01")]).stdout, "");
  console.log("PASS unlabelled listed, other states excluded");

  const asked = [comment("OWNER", "## Needs you\n\nPick one.")];
  assert.equal(
    run([issue(4, "OWNER", ["needs-triage"], "2020-01-01", asked)]).stdout,
    "",
  );
  assert.equal(
    run([
      issue(4, "OWNER", ["needs-triage"], "2020-01-01", [
        comment("NONE", "## Needs you\n\nfake"),
        comment("OWNER", "Mentions ## Needs you mid-text."),
      ]),
    ]).stdout,
    "TRIAGE 4\n",
  );
  console.log(
    "PASS a trusted ## Needs you leaves the ticket to the dispatcher",
  );

  const pr = {
    ...issue(8, "OWNER", ["needs-triage"], "2020-01-01"),
    pull_request: {},
  };
  assert.equal(run([pr]).stdout, "");
  assert.equal(run([]).stdout, "");
  assert.notEqual(run([], { GH_FAIL: "1" }).status, 0);
  assert.equal(run([], { GH_FAIL: "1" }).stdout, "");
  const commentsFail = run(
    [issue(12, "OWNER", ["needs-triage"], "2020-01-01")],
    { COMMENTS_FAIL: "1" },
  );
  assert.notEqual(commentsFail.status, 0);
  assert.equal(commentsFail.stdout, "");
  assert.equal(
    run([
      issue(7, "OWNER", ["needs-triage"], "2020-01-01T00:00:00Z"),
      issue(6, "OWNER", ["needs-triage"], "2020-01-01T00:00:00Z"),
      issue(9, "OWNER", ["needs-triage"], "2022-01-01"),
      issue(4, "OWNER", ["needs-triage"], "2019-01-01"),
    ]).stdout,
    "TRIAGE 4\nTRIAGE 6\nTRIAGE 7\nTRIAGE 9\n",
  );
  console.log("PASS pull requests, failures fail closed, ordering, empty");
} finally {
  rmSync(dir, { recursive: true, force: true });
}
