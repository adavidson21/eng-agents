---
description: "Release check: run every repo of a product against its own tests on a branch, then write the evidence for each failing or flaky Acceptance flow. Never posts, pushes or merges. Usage: /validate <product> [-- <branch>]"
agent: investigator
---

Release check. Arguments: **$ARGUMENTS**. Everything before ` -- ` is the product (below, `<product>`); everything after it is the branch (below, `<branch>`; none means each repo's default branch).

Ask nothing in this command. Change no code, guide or note: this command only runs tests and writes its own work folder. The engineer makes the ship decision in Workshop (Builds, Ship check), from what you write.

## Step 1: Flows and repos

- Run exactly `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Get-Knowledge.ps1" -Product "<product>" -Flows`. If it lists no flows, stop and say: `<product> has no Acceptance flows. Add the flows you check by hand in Workshop (Builds, Ship check), then run /cover <product>.`
- Run exactly `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Get-Knowledge.ps1" -Product "<product>"`. Its Product block lists the repos. Keep the ones that are workspace folders with a `.git` folder. If none is left, stop and say so.

## Step 2: The work folder

Make `.work/validate-<product slug>-<yyyyMMdd-HHmm>/` (the slug: lower case, spaces as dashes) and write `workitem.md` in it:

```
# Release check: <product> at <branch, or "the default branch">

- Type: Release check
- Coverage: <product>
- Repos: <repo>, <repo>
- Branch: <branch, or ->
- Started: <yyyy-mm-dd HH:mm>
```

The `Coverage:` line is how Workshop ties this folder to the product. Keep it exactly.

## Step 3: Run the checks

Run exactly, from the workspace root (it takes a while: every repo's suite, twice for a repo that fails):

`{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/tests/Invoke-ReleaseChecks.ps1" -Folder ".work/validate-<...>" -Repos "<repo>,<repo>"` and add ` -Ref "<branch>"` when there is a branch.

It ends with one `Release:` line. Never run the suites yourself instead, and never edit what it wrote.

## Step 4: Evidence

Read `.work/validate-<...>/tests/results-after.json`. For each flow in Step 1 whose status there is `fail` or `flaky`, or that is missing from `flows` (no test ran for it), write one section to `.work/validate-<...>/evidence.md`:

```
## FLOW-<n>: <name>

- Status: Failing | Flaky | No test ran
- Expected: <the flow's "then" part, word for word>
- Saw: <the failure's error from results-after.json, first line; "passed on a retry" for flaky; "-" when no test ran>
- Test: <repo> <test title>
- Likely cause: <see below, or "Not clear from the history.">
- Check by hand: <one sentence: the one thing to click on the release build to settle it>
```

**Likely cause** (failing flows only): in that repo, list the commits the release adds, `git -C <repo> log --oneline <merge base>..<source commit>` (both are in `.work/validate-<...>/<repo>/context.md`), keeping only the ones that touch the flow's Pages or the files the failing test opens. Name at most 2, with their PR number when the message has one (`Merged PR 4812: ...`). Say "Not clear from the history." rather than guess.

Start the file with `# Evidence` and one line: how many of the product's flows passed, failed, were flaky and had no test. With nothing to report, write only that line and `Every flow passed.`

## Step 5: Reply

Reply in at most 6 lines, for the engineer:

1. The `Release:` line from Step 3, word for word.
2. One line per failing flow: `FLOW-<n> <name>: <Saw>. <Likely cause>`.
3. Flaky and no-test flows on one line each, if any.
4. `The decision is yours in Workshop: Builds, Ship check.`

Never post a comment, push, merge or change a work item.
