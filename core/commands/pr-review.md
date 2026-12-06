---
description: "First-pass review of a teammate's pull request (Azure DevOps or GitHub). Drafts comments in .work/pr-<id>/review.md; never posts. Usage: /pr-review <PR link or number> [repo folder or ADO connection] [again] [run]"
agent: pr-reviewer
---

Review pull request **$1**. Arguments: **$ARGUMENTS**

## The files

A first-pass review of someone else's pull request lives in `.work/pr-<id>/` (written by `/pr-review`). It is not pipeline state and has no gates:

| File | Purpose |
|---|---|
| `context.md` | The PR: repo folder, branches, source commit, the exact `git` commands to read it, changed files, description, linked work items. Written by `Get-PullRequest.ps1`. |
| `threads.md` | Comments already on the PR. |
| `review.md` | Draft comments for the engineer to post. Has a `Reviewed commit:` line. Older reviews move to `history/`. |
| `tests/`, `ui/` | With `run`: the regression suite's and UI checks' results on the PR's commit, written only by `Invoke-PrChecks.ps1`. |

`.work/_retro/<date>.md` holds cross-item retros (`/retro --since`).

This is someone else's PR. You draft comments for the engineer. You never post, vote, approve, or reject, and you never check out the PR. With `run`, `Invoke-PrChecks.ps1` runs the PR's commit in a throwaway worktree of its own; you still never check it out or change the repo folder.

## Step 1: Check the arguments

- `$1` is a PR link (Azure DevOps: it contains `/pullrequest/<number>`; GitHub: it contains `/pull/<number>`) or an Azure DevOps PR number.
- Any other argument is the word `again` (review again even if the commit was already reviewed), the word `run` (also run the repo's regression suite and UI checks on the PR's commit, Step 5b), or a repo folder in the workspace or an ADO connection name (only needed with a number).
- If `$1` is empty, stop and reply: `Usage: /pr-review <PR link or number> [repo folder or ADO connection] [again] [run]`.

## Step 2: Fetch the PR

For an Azure DevOps link, run exactly this command:

```
{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/ado/Get-PullRequest.ps1" -Url "$1" -WorkRoot ".work"
```

For a GitHub link (`.../<owner>/<repo>/pull/<number>`), run exactly this command instead:

```
{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/github/Get-GitHubPullRequest.ps1" -Url "$1" -WorkRoot ".work"
```

For a number, run exactly this command, adding `-From "<repo folder or connection>"` at the end if one was given:

```
{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/ado/Get-PullRequest.ps1" -Id $1 -WorkRoot ".work"
```

- If it succeeds, the last line is the folder (`.work/pr-<id>`). Remember it.
- If the line before it starts with `ALREADY:` and neither `again` nor `run` was given: tell the engineer "This commit was already reviewed. The review is in `<folder>/review.md`. Run `/pr-review $1 again` to review it again." and stop.
- If the error contains:
  - `AMBIGUOUS:` or `UNKNOWN:`: ask "Which repo folder or ADO connection is this PR in?" Run the number command again with `-From "<their answer>"`.
  - `NOCONN:`: tell the engineer the link's server and collection are not in their ADO `config.json`, and stop.
  - `NOTOKEN:` (GitHub): tell the engineer the line (it says how to save a GitHub token), and stop.
  - `BADURL:` or `NOTFOUND:` (GitHub): show it in one line, and stop.
  - `NOREPO:`: tell the engineer which repo to clone into the workspace (the error names it and its URL), and stop.
  - `FETCH:`: show the git error in one line, and stop.
- Any other failure: show the error in one line and stop. Do not try other ways to get the code.

## Step 3: Read the context

- Read `context.md` and `threads.md` in the folder.
- Note the repo folder, the source commit (`<src>`, first 7 characters), and the merge base (`<base>`). Every git command below uses the exact commands from the "Read the code with" table in `context.md`.
- Read the repo guide: `<repo>/AGENTS.local.md` if it exists, otherwise `<repo>/AGENTS.md`. If neither exists, say "No repo guide for `<repo>`; reviewing against general rules only." and continue. (These describe the repo, not the PR, so reading them from disk is fine.)
- If `context.md` lists more than 40 changed files or more than 1500 changed lines, tell the engineer: "This PR is large (`<n>` files, `<lines>` lines). I will review the code files and skip generated files, lock files, and snapshots." Then continue.

## Step 4: Read the diff

- Run the "Changed files" command.
- For each changed file, run the "One file's diff" command. Skip generated files, lock files (`package-lock.json`, `*.lock`), migrations' `Designer` and snapshot files, and binary files; list them under "Checked and fine" as skipped.
- When a change only makes sense with more of the file (a method's callers, a class's fields), run "A whole file as of the PR" for that file, or "Find text in the PR's code" for the callers. Never open the file from disk.
- Stop reading more context for a file once you can judge it. Do not read more than about 15 extra files in total.

## Step 5: Pass 1, intent

- For each acceptance criterion in the linked work items, mark `Met`, `Partly met`, `Not met`, or `Not visible` (the diff does not show enough to tell) and give the file and line, or the test, as evidence.
- If no work item is linked, use the PR description's stated goal as the one criterion.
- List changes in the diff that no criterion and no part of the description asked for.

## Step 5b: Checks and Acceptance flows

**Flows.** When the repo map matches the repo to a product, run exactly `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Get-Knowledge.ps1" -Product "<product>" -Flows`. A flow is **touched** when a changed file serves one of its Pages (a component, route, template or style of that page, or an API it calls) or changes the behavior its steps name. Judge from the diff; when unsure, count it as touched.

**Run** (only with `run`). Run exactly:

```
{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/tests/Invoke-PrChecks.ps1" -PrFolder "<folder>"
```

It can take several minutes. Its last three lines are the Tests line, the UI line and `Checks: PASS`, `Checks: FAIL` or `Checks: SKIPPED <why>`. Then read `<folder>/tests/results-after.json` when it exists:

- Each entry in `failures` is a `blocking` comment on the test's file: the test passed on the base and fails on the PR. Entries in `preExisting` failed on the base too: list them under "Checked and fine" as already failing, not comments.
- `UI: FAIL`: read `<folder>/ui/results-after.json` and add one `blocking` comment per page problem (console error, failed load), naming the page.
- `Checks: SKIPPED`: copy the reason into the Checks section; it is not a finding.

**Flow status**, for each touched flow, from `flows` in `results-after.json`: `pass` is Passing, `flaky` is Flaky, `fail` is Failing (a `blocking` comment unless the failure is in `preExisting`), and a flow with no entry is No test (a `should-fix` comment: "This touches <flow name>; can we add a `[FLOW-<n>]` e2e test for it?"). Without `run`, every touched flow is `Not run`.

## Step 6: Pass 2, problems

Go through every changed code file against this list and the repo guide. Only keep findings that pass the four rules in your agent instructions.

1. **Correctness:** wrong logic, null handling, edge cases, off-by-one, wrong conditions, async/await misuse (`.Result`, `.Wait()`, fire-and-forget, `CancellationToken` not passed where the pattern does).
2. **Security and authorization:** missing authorization on a new endpoint, input not validated, secrets or personal data in code or logs, SQL built from strings, internal details returned to clients.
3. **Contracts:** API, DTO, event, or database changes that break callers, without a version or migration.
4. **Error handling:** swallowed exceptions, missing validation, errors that leave data half-written.
5. **Data integrity:** missing transactions across writes, race conditions, EF Core queries inside loops (N+1), missing `AsNoTracking()` where the repo uses it.
6. **Patterns:** what the repo guide says to follow (layers, naming, DI lifetimes). Angular: subscriptions cleaned up, no new `any`, the repo's state pattern.
7. **Tests:** meaningful new logic with no test, tests that test implementation details, skipped or commented-out tests, Playwright tests that call a real environment or use fixed waits.
8. **Build and deploy:** Dockerfile, pipeline, config, or package changes that could break a build or a deploy.
9. **Leftovers:** debug logging, commented-out code, TODOs added without a work item, magic numbers or strings with business meaning.
10. **AI-looking code:** needless abstraction, duplicated helpers that already exist in the repo (check with "Find text in the PR's code").

Drop anything already raised in `threads.md`.

## Step 7: Write review.md

- Start from `{{ENG_HOME}}/templates/pr-review.md`. Write it to the folder as `review.md`.
- `Reviewed commit:` is the first 7 characters of the source commit. `Reviewed:` is today's date.
- Recommendation:
  - `Request changes` if there is any `blocking` comment, any criterion is `Not met`, or `Checks: FAIL`.
  - `Needs clarification` if a question for the author would decide whether it is correct.
  - `Approve after optional cleanup` if the only comments are `optional`, or there are `should-fix` comments you would not hold the merge for.
  - `Approve` if there are no comments.
- Risk: `high` for security, data, contract, or deploy changes; `medium` for business logic; `low` for small, well-tested, or cosmetic changes.
- Number comments `C1`, `C2`, ... with `blocking` first. Each has exactly the four lines (`File`, `Line`, `Severity`, `Why`) and the comment as a `>` quote, in the template's format. `Line` is the line number in the PR's version of the file.
- Write each comment the way a teammate would say it: casual, short, specific, and kind. One or two sentences. Suggest the fix when it is simple. No "Great work, but...", no lectures.

## Step 8: Hand off

- Tell the engineer in four lines or fewer: the recommendation, the risk, the Checks line and the touched flows (Passing, Failing, No test), how many comments of each severity, and the blocking ones in one line each. Without `run`, when flows were touched, add: "Run `/pr-review $1 again run` to prove them."
- End with: "Comments are drafts in `<folder>/review.md`. Edit them and post the ones you agree with on the PR yourself: `<PR link from context.md>`."
- Do not offer to post them.
