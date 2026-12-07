---
description: "Backfill regression tests for a product: one hands-off Quick change per UI repo that turns its Acceptance flows (else its main pages) into end-to-end tests and runs them in CI. Usage: /cover <product> [-- <area or pages>]"
agent: investigator
---

Backfill regression tests. Arguments: **$ARGUMENTS**. Everything before ` -- ` is the product (below, `<product>`); everything after it is the area (below, `<area>`; none means the main pages).

Ask nothing in this command. What you cannot find out becomes a gap (core rule 3). Change no product code: this command only writes repo guide tables and creates work items. The tests themselves are written by the items it creates, which Workshop builds hands-off.

## Step 1: Find the product's UI repos

- Run exactly `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Get-Knowledge.ps1" -Product "<product>"`. Its Product block lists the repos. If the product is not in Workshop's Settings, use the repo map's row for it.
- Keep only repos that are workspace folders with a `.git` folder and a UI: their guide's `Stack:` line names `angular` or `playwright`, or the guide has a `## UI checks` table.
- If none is left, stop and say: `No UI repo for <product>: nothing to cover.`

## Step 2: Make sure each repo has a suite

For each UI repo, read its guide (`AGENTS.local.md`, else `AGENTS.md`). With the Tandem tools, `tandem_tests_detect` answers the questions below (config, testDir, routes for Step 3):

- **Has a `## Regression tests` table:** go on.
- **Has `playwright.config.*` but no table:** add the table to the guide (template in `{{ENG_HOME}}/templates/repo-agents.md`): Install from the lock file (`npm ci` for `package-lock.json`), CI as `/onboard-repo` finds it (else `none`), Command from `package.json`'s e2e script, else `npx playwright test`; Runner `playwright`; Folder the config's testDir.
- **No Playwright at all:** add the table with Command `npx playwright test`, Runner `playwright`, Folder `e2e/`, and remember that this repo's item must set the suite up first (Step 4).

Changing a guide table is the only edit this command makes in a repo. List each one in your reply.

## Step 3: Pick what to cover

**Acceptance flows first.** Run exactly `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Get-Knowledge.ps1" -Product "<product>" -Flows`. When it lists flows:

- Give each flow to the UI repo that serves its Pages (match them to the repo's routes), or, with no Pages, the repo whose pages its steps name. With one UI repo, every flow is its. A flow you cannot place goes to the first UI repo; say so in Step 5.
- With an area, keep only the flows whose name, steps or Pages match it.
- Skip a flow that already has a `[FLOW-<n>]` test in the suite's Folder (search the test titles).
- Each flow left is one acceptance criterion, copied word for word with its id first: `FLOW-<n>: Given ..., when ..., then ...`. Never reword it or add to it. At most 8 per item; a repo with more gets a second item.

**No flows at all:** at most 5 pages per repo. Take them from, in order: the area `<area>` (page paths or a feature name you find in the routes), else the guide's `## UI checks` Pages, else the app's top-level routes (read the router file the guide's patterns name). Skip a page that already has tests in the suite's Folder for its main action (search the test titles and `page.goto` paths). For each page, write one acceptance criterion for what it does **today**, from the code you read: `Given <page> with mocked data, When <its main action>, Then <what the person sees>`. Never describe behavior you did not see in the code. Then say in Step 5: "<product> has no Acceptance flows yet. Add the flows you check by hand in Workshop (Builds, Ship check) and run `/cover <product>` again."

A repo with nothing left to cover gets no item, unless it needs the CI pipeline (Step 4): then one item with no criteria but "The pipeline runs the existing suite on every PR", which only adds it.

## Step 4: Create the items

One local item per repo (two when it has more than 8 flows), run exactly:

```
{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/work/New-LocalWorkItem.ps1" -WorkRoot ".work" -Title "Regression tests for <repo>: <flows or pages, short>" -Description "<sentences>" -AcceptanceCriteria "<the criteria, one per line>" -Repos "<repo>" -Areas "<the suite's Folder>" -Coverage "<product>"
```

The description:

- Always: "Add end-to-end tests for what these pages do today, with every API mocked. No change to product code."
- With flows: "Each criterion is an Acceptance flow: title its test with the criterion's AC id and the flow id, like `[AC-1] [FLOW-3]`."
- For a repo with no Playwright: "First set up Playwright (`tandem_tests_ensure_env` when available): a config whose webServer starts the app with mocked APIs, and one smoke test."
- **CI.** When the guide's Regression tests CI row is `none` or missing, run exactly `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/ado/New-E2ePipeline.ps1" -Repo "<repo>" -Check`. When it prints `Pipeline: yes` (Azure DevOps Services or Server): "Also add the pipeline: in the repo, run `{{PS}} -NoProfile -ExecutionPolicy Bypass -File '{{ENG_HOME}}/scripts/ado/New-E2ePipeline.ps1' -Repo . -Install '<Install>' -Command '<Command>' -Folder '<Folder>'` (the repo guide's Regression tests table) and commit the `azure-pipelines-e2e.yml` it writes, unchanged." Then set the guide's CI row to `azure-pipelines-e2e.yml` (a guide table edit, listed in your reply), and keep its Host and Pool lines for Step 5. With `Pipeline: no`, add nothing and say in Step 5: "No CI template for <host> yet: run the suite in its pipeline by hand."

Its last output line is the new folder.

## Step 5: Hand off

- Say in one line per item: its id, repo and how many flows or pages. Then: "Workshop builds these hands-off as Quick changes; you publish each PR. Every build after that runs them."
- For each item that adds the CI pipeline: "After the PR merges, register `azure-pipelines-e2e.yml` in Azure DevOps (Pipelines, New pipeline, Existing Azure Pipelines YAML file) and add it to main's Build validation policy, so it runs on every PR." This step needs a person with rights on the project; Tandem cannot do it.
- When its Pool line says self-hosted: "It runs on the agent pool `<pool>` (`agentPool` in eng-agents `config.json`, else `Default`). Check that pool exists and its agents have Node 22 or internet access."
- If the workspace has no Workshop, say: "Run `/start <id> quick` for each."
