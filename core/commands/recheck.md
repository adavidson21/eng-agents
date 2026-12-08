---
description: "Check a built item again before you publish it: bring the latest base into each branch, then rerun the build, unit tests and regression suite. Never pushes or publishes. Usage: /recheck <id>"
agent: writer
---

Check work item **$1** again. It was built a while ago, so the base may have moved and the old results may no longer hold. Ask nothing in this command. Change no code, test, guide or note: you only catch up with the base, run checks and write `recheck.md` and a `progress.md` entry. Never push, publish, open a PR or post anything.

## Step 1: Find the work folder

- Find the folder in `.work/` that starts with `$1-`. If there is none, stop and say so.
- Read `repos.md`. For each repo, take its base from the **Base** column (`origin/main` if there is no Base column) and its Path when it has one.
- Read each repo's guide (`<repo>/AGENTS.local.md` if it exists, otherwise `<repo>/AGENTS.md`) for its Build and All unit tests commands, and whether it has a `## Regression tests` table.

## Step 2: Catch up with the base

Follow "Catch up with the base" in `{{ENG_HOME}}/guides/pipeline.md` for each repo, and keep each repo's `rebase=` value. On a conflict, stop: write `recheck.md` (Step 4) with `Result: CONFLICT`, add the `progress.md` entry, and reply `Needs you: <repo> conflicts with <base> in <files>.` Run no checks after a conflict.

## Step 3: Run the checks

Run them for every repo, whether or not the base moved: a check that passed days ago is what this command makes sure of.

- Its **Build** command if its guide has one, then its "All unit tests" command. With the Tandem tools: `tandem_checks_run` kind `build`, then `unit`, with the item. A failure listed in `baseline.md` was failing before this item: note it, it is not a fail.
- If its guide has a `## Regression tests` table, run exactly (in its Path when it has one):

  ```
  {{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/tests/Test-Suite.ps1" -WorkFolder "<work folder>" -Repo "<repo or its Path>" -Guide "<repo guide path>" -Name after -Base "<base>"
  ```

  Its last line is the result. Entries in `preExisting` failed before this item: not a fail.

Never fix anything here. A failure is the result, not a task.

## Step 4: Write recheck.md

Write `recheck.md` in the work folder (replace an older one: Workshop reads only the newest check):

```
# Check again: <id>

- At: <yyyy-mm-dd HH:mm>
- Result: PASS | FAIL | CONFLICT
- Base moved: yes | no

## <repo>

- Catch up: rebase=<clean, merged, none, skipped or conflict>
- Build: <pass, fail, or none>
- Unit tests: <pass, fail, or not run> <passed count when known>
- Regression tests: <the Tests line from Test-Suite.ps1, word for word, or "none in this repo", or "not run">
- Failing: <each failing build error or test name, one per line under this, or "none">
```

`Result:` is PASS only when every repo's build, unit tests and regression tests passed or had none. `Base moved:` is yes when any repo's catch up was `clean` or `merged`.

## Step 5: Hand off

- Add a `progress.md` entry for `/recheck` with a `- Stats: recheck=<PASS, FAIL or CONFLICT> rebase=<each repo's value, comma separated>` line.
- Reply in at most 4 lines: the result, whether the base moved, each failure in one line, then `PASS`: `Ready to publish in Workshop (Builds).` / `FAIL` or `CONFLICT`: `Not ready: fix it from Builds (Fix it) or by hand, then check again.`
- When a branch was rebased (`rebase=clean`), say so: its commits have new ids, and nothing was pushed.
