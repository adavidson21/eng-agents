# Pipeline

How each phase works, why it is shaped this way, and what to do when it goes wrong. Daily commands are in the [README](../README.md). Which agent runs each command, and what it may do, is in [Customization](customization.md#agents).

```
/scope <idea>          (optional, before any work item exists) epic, features, stories   GATE: /approve scope-<name>
/slice scope-<name>    features and stories in build order, mapped to code              GATE: /approve scope-<name> milestones
/backlog scope-<name>  ADO import file (default), ADO items, or local items
/start <id> feature    fetch work item, create .work/<id>-<name>/, confirm repos, create branches
                       (add a repo folder or ADO connection as a 3rd argument for another collection)
/spec <id>             questions one at a time, then spec.md, plan.md and tasks.md
                       (files per repo, pattern to follow, test plan, small tasks)  GATE: /approve <id>
/spec <id> plan|tasks  redo the plan or the tasks on their own (older items, or after big edits)
/do-task <id> <n>      one task per fresh session, TDD, commit      repeat
/review <id>           pass 1 spec, pass 2 quality                  accept findings as tasks
/pr <id>               short title and description per repo
You push (or approve the agent pushing) and open the PR. Your normal review and CI/CD take it to production.
```

## More commands

The main flows are in the [README](../README.md#daily-use). Everything else:

| Work | Run |
|---|---|
| Shape an idea with you first | `/shape <idea>` (or `/shape triage-<name>` after a triage): rounds of up to 5 questions in `.work/shape-<name>/questions.md`, a running `understanding.md`, then `brief.md`. Answer in Builds (or `answers.md`) and run `/shape shape-<name>` again; `/shape shape-<name> brief` writes the brief now. Then `/scope shape-<name>` or `/refine shape-<name>`. |
| Triage a request before work starts | `/triage <ADO id> [note]` or `/triage <the request in words>`: writes `.work/triage-<id>/triage.md` with a summary, what it touches, questions for the requester, a size, a suggested route (delegate or do it yourself) and a suggested path (interview, brief or decline). Never posts. Then `/shape triage-<name>` (interview) or `/shape triage-<name> brief` (skip to the brief). Builds in Workshop runs it from a button. |
| Define one story or bug | `/refine <title>` → `/approve refine-<name>`. Writes `refine.md` with a description and Gherkin acceptance criteria, ready to publish (Builds publishes it to ADO). For anything epic-sized, use `/scope`. |
| Hand work to a teammate | `/handoff <ADO id> <name>`: a brief with context, acceptance criteria, where to start and what to watch. Posts nothing. |
| An error log: probable root cause, why, and a fix | Paste it on Fix a bug in Builds (**Error log**), or put it in `.work/spike-log-<name>/log.md` and run `/spike spike-log-<name> --log`. It checks the configuration before the code and prefers a fix that changes no code. Changes nothing. |
| First pass on a teammate's PR | `/pr-review <PR link>` (or **PR reviews** in Builds). Drafts comments in `.work/pr-<id>/review.md`; you post the ones you agree with. Never checks out the PR or posts anything. |
| Ask or capture from Workshop | Type in the hub in Workshop's Builds (Chat tab). It runs `/hub <request>`: captures become proposals you accept, questions are answered from your repo map, repo guides and code, with sources. It writes nothing but its own two files and never changes ADO or git. |
| Prep a 1:1 | **Draft talking points** in Workshop's People runs `/one-on-one <packet>`, or run `/one-on-one <person>` to draft from Workshop's MCP tools in chat. It drafts wins, follow-ups, blockers, growth topics and 3 questions from the app's packet; it never rates or judges anyone. |
| Technical spec with diagrams | `/tsd <product or repo> [repo ...]` → new session → `/check-docs .work/tsd-<name>/tsd.md` → revise → `/publish tsd-<name>` |
| Drive it from the browser | Builds in [Workshop](https://github.com/adavidson21/workshop): it runs each step in opencode (see [Dashboard](#dashboard)) |
| Hands-off build after the plan | Builds: **Approve and build**. It runs tasks, review, and PR text, each step in a new session, and stops only when it needs you (see [Autopilot](#autopilot)) |
| Is the pipeline helping? | `/stats [--since yyyy-MM-dd]`: days to PR, review rounds, rework, and which gates you approve as written (see [Measuring the pipeline](#measuring-the-pipeline)) |
| Learn from an item | `/retro <id>` after review: what caused rework and up to 5 rules; tick the ones to save. `/retro --since <date>` finds mistakes that repeat across items. |
| Standup update | `/standup [days back]` (default 1, or 3 on a Monday) |
| Cloudflare (your own computer, with Workshop's Cloudflare connector on) | `/cloudflare <what you want>` proposes a change set (DNS, a Worker on a custom domain, Pages projects and variables, rollbacks) that you approve in Workshop's Approvals; `/cloudflare why <worker or project>` reads a failed build's log; `/cloudflare cf-<name> check` confirms what was applied. Agents never hold the token and never apply anything. |
| New repo in the workspace | `/onboard-repo <folder>` |
| New product, ready for its first build | `/onboard-product <product>` (repo guides, product note, gaps to answer, a trial run) |
| The flows you check by hand before a release | `/product-notes add <product> flow: Given ..., when ..., then ...`, or Workshop's Builds, Ship check. They are the product note's Acceptance flows, `FLOW-<n>`. |
| A built item sat a while: is it still good to publish? | `/recheck <id>` (brings the latest base into each branch the way `/pr` does, then reruns the build, unit tests and regression suite and writes `recheck.md`; never pushes or publishes. Workshop's **Check again** runs it) |
| Release check: can this branch ship? | `/validate <product> [-- <branch>]` (runs every repo's suite on the branch in throwaway worktrees, then writes the evidence for each failing or flaky Acceptance flow; Workshop's Ship check starts it and records your decision) |
| Regression tests for a product that has few | `/cover <product> [-- <area>]` (one hands-off Quick change per UI repo that turns its Acceptance flows, else its main pages, into end-to-end tests, and adds an Azure DevOps pipeline when none runs them) |
| Prove a teammate's PR without clicking through it | `/pr-review <PR> run`: the regression suite and UI checks on the PR's commit, in a throwaway worktree, and which Acceptance flows it touches (Passing, Failing, No test) |
| Your code review comments (Send back in Workshop) | `/revise <id>`: each comment becomes a fix task, an answer or a declined note; comments marked as rules are remembered. Workshop runs it, then the build comes back to Publish as the next revision. |
| A published PR's CI failed, or it conflicts with its base | `/pr-fix <id> ci` or `/pr-fix <id> conflict`: fixes it on the branch (a merge of the base for a conflict) and never pushes. Workshop runs it after Publish and shows **Push fix**. |
| Work item in another ADO collection | `/start <id> <lane> <repo folder or connection>` |

**Workshop holds the tokens.** With Workshop installed and started once, `install.ps1` adds Workshop to opencode as an MCP server (`workshop`): its tools for agents, the tools of MCP servers you add in Workshop, and approval status. The GitHub scripts read through Workshop when no token is set here, so a GitHub token can live in the Mac Keychain.

**Tandem's own tools.** With Node installed, `install.ps1` also adds Tandem's MCP server (`tandem`): repo state, commits of named files, the repo guide's build and test commands with results as data, UI checks, the regression suite, and Playwright setup and test skeletons. Commands use them when they are there and fall back to command lines when they are not. Details in [core/scripts/mcp/README.md](../core/scripts/mcp/README.md).

## Design choices

Built for a slower model that needs explicit procedures.

| Choice | Why |
|---|---|
| Every command is a numbered list of steps | Weaker models follow procedures far better than goals. |
| Every command re-reads files from disk | Nothing has to be remembered across sessions. |
| Gates are a `Status:` line, set by `/approve` or by you | Approval is a fact on disk, not a judgment the model makes. |
| One task per fresh session | Context stays small. Long sessions are where weaker models drift. |
| Agents have narrow permissions | A planner that cannot edit code cannot start coding. |
| Stop after 3 failures | Prevents long loops that make things worse. |
| Verify output is pasted into `progress.md` | No "it should work now" without proof. |
| A template for every file | Filling blanks is more reliable than free-form writing. |

## Gates

A gate is the `Status:` line at the top of a file. Nothing moves past a gate until you approve it. Approve with a command, so you never have to edit the line by hand:

| File | Created by | Approve with | Checked by |
|---|---|---|---|
| `spec.md` and `plan.md` (one gate, with `tasks.md`) | `/spec` | `/approve <id>` (approves both) | `/do-task` (feature lane) |
| `bug.md` | `/bug` | `/approve <id>` | `/do-task` (bug lane) |
| `quick.md` | `/quick` | `/approve <id>` | `/do-task` (quick lane) |
| `tsd.md` | `/tsd` | `/publish tsd-<name>` (approves and moves it) | `/tsd` (refuses to overwrite an approved TSD) |

```mermaid
flowchart LR
  draft["Status: DRAFT"]:::draft
  edit("You review and edit the file,<br/>or re-run the command"):::step
  appr["Status: APPROVED"]:::ok
  next("Next phase runs"):::step

  draft --> edit
  edit -->|"/approve id"| appr
  edit -.->|"or edit the line yourself"| appr
  appr --> next

  classDef draft fill:#fef9c3,stroke:#a16207,color:#111111
  classDef ok fill:#dcfce7,stroke:#15803d,color:#111111
  classDef step fill:#ffffff,stroke:#334155,color:#111111
```

**`/approve <id> [spec|plan|bug]`** (planner)

- With no file named, it approves the first DRAFT in this order: `spec.md`, `plan.md`, `bug.md`. Name one to be explicit: `/approve 12345 plan`.
- It refuses a plan while the spec is still DRAFT, and refuses anything on a paused item.
- If "Open questions" still has items, it shows them and asks. Yes marks each one `(accepted risk)`; no stops so you can answer them first.
- It first shows three lines: what is being approved, how many criteria, tasks and assumptions it covers, and the one thing to watch.
- For a feature it approves `spec.md` and `plan.md` together (the one gate).
- It changes only the `Status:` line, logs to `progress.md`, and gives the next command (usually `/do-task <id> 1` in a new session).
- Before approving, it checks the file's `Draft-hash:` line (written by `Set-DraftHash.ps1` when the drafting command finished) and logs whether you approved the draft as written, edited it first, or it had no hash. It never blocks. `/stats` turns this into an as-written rate per gate, which shows the gates you never change.

Editing the line yourself still works; the next command reads whatever is on disk. Agents never set `APPROVED` in any other command. To send a draft back, leave it as DRAFT, add notes under "Open questions", and re-run the same command. It refines the draft instead of starting over.

## Lanes

| Lane | Use when | Flow |
|---|---|---|
| Feature | New behavior, or more than 3 files of change | Full pipeline |
| Quick | Small work: one repo (not shared), 1 to 3 tasks, no schema or API contract change, clear acceptance criteria | `/start <id> quick` → `/quick` → `/approve` → `/do-task` (repeat) → `/review` → `/pr`. See [Quick lane](#quick-lane). |
| Bug | A defect with a reproducible symptom | `/start` → `/bug` → `/approve` → `/do-task` (repeat) → `/review` → `/pr` |
| Scope | The work is an idea, not work items yet | `/scope` → `/approve` → `/slice` → `/approve` → `/backlog`. Then each story runs the feature lane. See [Scoping](#scoping-before-work-items). |
| Spike | You do not know enough to write a spec, or someone asks "how hard would it be to...?" | `/spike` writes `findings.md` and a shareable `brief.html` with Business, Engineering and Leadership views (`--for <lens>` picks the one it opens on). No code changes. Good input to a later `/spec`. |
| Docs | Writing or updating documentation | `/docs` (writer) → new session → `/check-docs` (reviewer fact-checks every claim) |
| TSD | A technical spec of a product or repos, told through diagrams | `/tsd` (writer) → new session → `/check-docs` (reviewer checks every box and arrow) → revise → `/publish tsd-<name>` (approves it and moves it to the product docs folder) |

Bug lane rules:

- `/bug` writes `bug.md` (symptom, code path, root cause with confidence) and a `tasks.md` with **at most 3 tasks**.
- Task 1 is always a test that fails because of the bug.
- If root-cause confidence is Low, `/bug` stops and points you to `/spike`.
- If the fix needs more than 3 tasks, it moves to the feature lane (`/spec`).

## Flow cards

Workshop's Builds starts and finishes work from **flow cards** (Builds 4.10.0). Each card is one of the flows below, and each step is a command here. A step marked *you* stops for you; a *fork* ends with path cards to pick from. Builds shows every stop in its Inbox.

| Card | Steps | Commands |
|---|---|---|
| Handle a request | Triage (you, fork: interview, skip to the brief, decline), Interview (you), Brief (you, fork: build it, fix it, investigate, hand to a person, decline) | `/triage` (its `Path:` line suggests the fork), `/shape triage-<name>` or `/shape triage-<name> brief`, then `/refine` or `/scope` from the brief |
| Build a feature | Spec and plan (you), Build, Review (you only on blockers), Ship (you) | `/start`, `/spec`, `/approve`, `/do-task`, `/review`, `/pr`; you push, open the PR and resolve the item. **Small change** is the quick lane. |
| Fix a bug | Root cause (you, with a repro), Fix, Review (you only on blockers), Ship (you) | `/start <id> bug`, `/bug` (reproduces it first; High confidence needs a repro), then as above |
| Fix a bug, from an error log | Diagnose, Diagnosis (you, fork: apply the change, fix it in code, investigate more, save as note, close) | `/spike spike-log-<name> --log` (Builds writes `log.md`, secrets masked): probable root cause, why, and a solution, configuration first (`Fix type:` Configuration, Data, Infrastructure or Code). Changes nothing. |
| Investigate | Investigate, Findings (you, fork: build it, fix it, write it up, save as note, close) | `/spike <question> [--timebox 1h\|2h\|4h\|1d]` |
| Plan an epic | Scope, Stories (you), Slice, Milestones (you), Create in ADO (you) | `/scope`, `/approve`, `/slice`, `/approve <folder> milestones`, `/backlog <folder> ado` |
| Hand to a person | Define (you), Assign (you), With them, Resolve (you) | `/refine`, `/approve`, `/handoff`; Builds assigns in ADO and nudges you after 3 working days with no movement |
| Write docs | Draft, Read draft (you), Fact-check, Final read (you), Save (you, fork: the repo or Notes) | `/docs` (its `sources.md` starts with `Doc: <path>`), `/check-docs`, `/publish docs-<name>`. Type **Technical spec**: `/tsd`, `/check-docs`, `/publish tsd-<name>` |

Review stops for you only when it finds blockers it cannot turn into fix tasks (autopilot's rule, [Autopilot](#autopilot)). Builds marks a spike closed with `closed.md` and a doc saved to Notes with `saved.md`; Workshop's docs/work-format.md has the rules.

## Quick lane

For small work even the feature lane's spec, plan and tasks cost more than they catch. `/quick <id>` (planner) writes `quick.md`, one file with the goal, acceptance criteria, assumptions, files and pattern to follow, plus a normal `tasks.md` (at most `quickTasks` tasks, default 3). You approve once with `/approve <id>`; `/do-task`, `/review` and `/pr` work as in the feature lane and read the criteria from `quick.md`. The branch is `dev/feature/<id>-<name>`.

`/quick` steps up to the feature lane on its own when the work needs more tasks than that, a second or shared repo, a schema, migration or API contract change, or acceptance criteria it cannot pin down: it sets `Lane: feature` in `repos.md`, writes what it found under Notes, logs `escalated=1`, and tells you to run `/spec`.

When to widen or narrow it: `/stats` shows quick items next to feature items (days to PR, review rounds) and how many stepped up. If quick items reach PR faster without more review rounds, it is working.

## Scoping (before work items)

Use this when you have an idea ("add a change request ticket type") and no work items yet. It ends with work items that `/start` can take, one per story.

| Level | What it is | ADO type |
|---|---|---|
| Epic | A version of the product, for example "Tickets v2.1" | Epic |
| Feature | The smallest piece a user can use on its own | Feature |
| Story | A piece of a feature; one `/start` run | User Story (`-StoryType` for Scrum's Product Backlog Item) |

| Step | Agent | What happens |
|---|---|---|
| `/scope <idea>` | product-manager | Reads the repo map, product docs, repo guides, and the code for what exists, and `git log` for recent changes. Asks at most 3 questions, one at a time (one is the epic if you did not name it). Writes `epics.md` (MVP features and Icebox) and `stories.md` (Gherkin acceptance criteria). |
| `/approve scope-<name>` | planner | Approves `stories.md`, and `epics.md` with it. |
| `/slice scope-<name>` | product-manager | Maps each story to real files (as local notes for the builder), makes every feature a vertical slice, sizes each story for one `/start` run, puts schema and setup work first, orders everything, writes a short description and release note per feature, and writes `milestones.md`. Lists every change it made to the stories. Runs `Export-Backlog.ps1 -Check` on the result. |
| `/approve scope-<name> milestones` | planner | Approves `milestones.md`. |
| `/backlog scope-<name> [csv\|ado\|local]` | product-manager | `csv` (default): `backlog.csv` for ADO's Import Work Items, as an Epic, Feature, story tree. `ado`: a dry run, your yes, then creates the items with parent links. `local`: one `L<number>` item per story. `ado` and `local` record ids in `published.md`, so a failed run continues where it stopped. |
| `/triage <ADO id> [note]` or `/triage <words>` | investigator | Before any work: fetches the item and its comments (`Get-WorkItem.ps1` into `.work/triage-<id>/`), reads the repo map, guides and code, and writes `triage.md`: summary, products and repos, related items, questions for the requester, `Route:` (delegate, myself, undecided) and `Size:`. A note after the id (who asked, why) goes in `note.md` and counts as part of the request. Run it again after the requester answers (comments, or `answers.md` in the folder). Never posts. |
| `/shape <idea>` | product-manager | Interviews you about an idea, one round per run, never in the chat: up to 5 questions with options and a recommendation in `.work/shape-<name>/questions.md`, a running `understanding.md` (your edits win), your answers in `answers.md`. When the problem, users, goals, MVP line and key rules are known (or `/shape shape-<name> brief`), writes `brief.md` with a Level and Size. `/shape triage-<name>` starts from a triage. `/shape shape-<name> more` asks another round. Then `/scope shape-<name>` or `/refine shape-<name>`, which ask only what the brief leaves open. |
| `/refine <title>` | product-manager | One story or bug: asks at most 2 questions, writes `.work/refine-<name>/refine.md` (Description, Gherkin Acceptance criteria, Notes for the builder). Gate: `/approve refine-<name>`. `/refine refine-<name>` revises a draft. |
| `/handoff <id> <name>` | writer | A brief for the person the work is delegated to, in `.work/handoff-<id>/handoff.md`. Posts nothing. |

Then run `/start <story id> feature` for each story, top to bottom. ADO gets only what product needs: a feature's two or three sentence description and its release note (in the field named by `releaseNoteField` in `config.json`), and a story's "As a ..." line, short context and 2 to 5 acceptance scenarios. Each story's "Notes for the builder" (where to look, similar code, dependencies) stay in `milestones.md`; `/spec` finds them through `published.md` and treats them as hints, so engineering still decides the implementation.

- To refine a draft, edit the file or add notes under "Open questions", then re-run `/scope scope-<name>` or `/slice scope-<name>`.
- To use an epic that already exists in ADO, answer the epic question with its id. `milestones.md` gets `Epic: #<id> <title>`. `ado` links the features to it; the CSV leaves the epic out and you link the features after the import.
- The scope folder shows on the dashboard with its next step.

## Technical specs (/tsd)

`/tsd <product>` documents a whole product from the repo map's Products block. `/tsd <repo> [repo ...]` documents named repos and offers to add the other repos in the same product.

| Step | What happens |
|---|---|
| Scope | Repos from the product block. You confirm the list. |
| Inventory | `inventory.md`: deployables, DbContexts and entities, external systems, entry points, background jobs, auth, status fields, deployment files. Every row cites a file. Config files are never opened; key names come from code. |
| Picks | It proposes flows and business processes. You pick 3 to 5 flows and 1 to 3 processes. It traces each through the code. |
| Write | `tsd.md` from the template. Each diagram copies a pattern from `templates/tsd-diagrams.md`. |
| Check | `Test-Mermaid.ps1` renders every block with mermaid-cli and reports the failing ones with the file line. Without mermaid-cli it runs static checks and the agent works through a checklist. |
| Fact-check | New session, `/check-docs .work/tsd-<name>/tsd.md`. Every box, arrow, entity, and column is checked against the code. |
| Revise | Edit `tsd.md` yourself or re-run `/tsd` (update). |
| Publish | `/publish tsd-<name>` is your approval. It warns if there is no fact-check or the check found errors, copies the TSD to the product's "Product docs" folder from the repo map (or a folder you name) as `technical-spec.md`, drops the agent comments, stamps `Approved: <date>`, and marks the `.work` copy `PUBLISHED`. You commit it. |

```mermaid
flowchart LR
  t1("/tsd product"):::step
  c1("/check-docs<br/>new session"):::step
  r1("Revise: edit tsd.md<br/>or /tsd update"):::step
  p1("/publish tsd-name"):::step
  live[("Product docs folder<br/>technical-spec.md")]:::ok
  wk["Draft in .work<br/>Status: PUBLISHED"]:::draft

  t1 --> c1
  c1 --> r1
  r1 -->|"more fixes"| c1
  r1 --> p1
  p1 --> live
  p1 --> wk
  live -.->|"later: /tsd update starts here"| t1

  classDef draft fill:#fef9c3,stroke:#a16207,color:#111111
  classDef ok fill:#dcfce7,stroke:#15803d,color:#111111
  classDef step fill:#ffffff,stroke:#334155,color:#111111
```

The `.work` copy is the draft; the published copy is the live one. A later `/tsd` update starts from the published copy, so edits you make there are kept.

**`/publish <folder>`** (writer) is generic: it handles any `.work` folder that holds a publishable document. Today that is `tsd.md`. To add another kind (for example spike findings), add a row to the table in `core/commands/publish.md` with its default destination and file name.

| Diagram | Mermaid type | Drawn from |
|---|---|---|
| System context | `flowchart` | Product block, external calls in code |
| Containers | `flowchart` with a subgraph per repo | Deployable projects, DbContexts, queues, HTTP clients |
| Database schema | `erDiagram`, one per DbContext | Migrations `*ModelSnapshot.cs`, else entity configs |
| Key flows | `sequenceDiagram` | Code path traced from the entry point |
| Business processes | BPMN-style `flowchart` (lanes, events, gateways) | Status fields, handlers, product block, product docs |
| Deployment | `flowchart` | Pipeline YAML, Dockerfile, IaC files |

Only `flowchart`, `sequenceDiagram`, and `erDiagram` are used, because doc editors often bundle an older Mermaid. Mermaid has no BPMN diagram, so processes use BPMN shapes and colors in a flowchart; the legend is in the TSD.

Better input gives better diagrams: fill in "External systems" and "Business processes" in each product block of the repo map, and link the product docs.

## Phase notes

**/start**
- A script creates the folder name and slug, so branch names are consistent: `dev/<lane>/<id>-<short-name>`.
- With several ADO collections, the script picks the connection from the optional third argument (a connection name or a repo folder), a `paths` mapping, the repo's `origin` URL, or `default`. If it cannot tell, the planner asks you. `workitem.md` records which connection it came from. Setup: [Connect to ADO](onboarding-company.md#3-connect-to-ado).
- If ADO is unreachable, offline mode creates the folder from a title you paste; then you paste the details into `workitem.md`.
- Proposes repos from the repo map and asks you to confirm.
- Never switches a repo with uncommitted changes (skips it). Asks before switching a repo that is on another item's `dev/` branch.
- Ends with a warm start: it writes `brief.md`, a two-minute read with the goal, the acceptance criteria as a checklist, the parent Feature and Epic, the last 5 comments, the repos and branch, up to 10 likely files, and the first tiny step. It prints the brief before the next command.
- The likely files are guesses from file names and commit messages that match words in the title. `/start` opens no files to find them, so it stays fast.
- `-Parents` on `Get-WorkItem.ps1` adds the parent Feature and Epic to `workitem.md`. If they cannot be fetched, the brief says "Parents unknown".
- `/start <id> [lane] --brief` adds the brief (off by default). The lane is optional: a Bug starts in `bug`, anything else in `feature`; type `quick` yourself.
- Records a test baseline in `baseline.md`: each repo's Pre-commit check (or All unit tests) result right after branching, before any change, with the failing test names. `/do-task` uses it to tell old failures from new ones. `--no-baseline` skips it, for example when a suite is very slow.

**/spec**
- Questions come one at a time with options and a recommendation, so you can reply "A" or "yes".
- At most 3 questions. If the item needs more, consider splitting it in ADO.
- Acceptance criteria the work item already states clearly are kept in its words, marked `(from work item)`. New ones are Given / When / Then.
- Then it drafts `plan.md` and `tasks.md` from the draft spec in the same run (below). One `/approve` covers all three: the feature lane has one gate, like the quick lane.

**Plan (drafted by /spec, or redone with /spec <id> plan)**
- Each repo section names a "pattern to follow": a real file that does something similar. This is the most effective way to get consistent code from a weaker model.
- The test plan maps every acceptance criterion to a test before any code exists.

**Tasks (drafted by /spec, or redone with /spec <id> tasks)**
- Each task touches one repo and at most 6 files, tests not counted (`taskFileCap` in the factory settings). Split big-looking tasks by hand before starting.
- A coverage table proves every acceptance criterion has a task.
- Every task has a "Human interface" line (page, button, endpoint, or command) so the implementer knows how a person meets the code.

**/do-task**
- Always in a new session. Checks the gate, the branch, and that the repo has no unrelated changes.
- Testing rules come from the repo's stacks (`Stack:` in its repo guide, files in `core/stacks/`). In `dotnet`, strict TDD: the failing run goes under `Red run` and the passing run under `Green run` in `progress.md`, with `red=<test name>` on the Stats line. If the "failing" run passed, the test does not test the change. `/review` checks the Red run.
- Before committing, runs the repo's Build and its Pre-commit check (or All unit tests), because the task's verify command only runs the new tests. A failure listed in `baseline.md` is noted, not chased; a new one counts toward the 3-attempt limit and blocks the commit.
- Stages only the task's files and commits with a short summary. You approve the commit.
- Ends with a Manual Validation Checklist: exact URL, exact click or command, exact result. It is saved in `progress.md`, and `/review` blocks on a missing or vague one and collects them all into `review.md`.

**/review**
- Runs every repo's unit tests, then reads the diff against `origin/main`.
- Pass 1 (spec) and pass 2 (quality) are separate, so spec checks are not skipped in favor of style comments.
- Verdict is `READY` only if tests pass, every criterion is `Met`, and there are no Blockers. Findings you accept are appended to `tasks.md`.
- `/review <id> auto` (used by autopilot) asks nothing: it turns every Blocker into a fix task and stops.
- Every finding has a category (`correctness`, `security`, `tests`, `spec`, `tdd`, ...), so `/retro` and `/stats` can group them. An earlier round's `review.md` is copied to `history/` before a new round, so no findings are lost.
- TDD evidence: for each .NET task, the reviewer checks the `Red run` in `progress.md` shows the new test failing for the expected reason. Missing or wrong is `Should fix` (category `tdd`); a Personal or Company rule can make it a Blocker.

**/pr**
- Title under 70 characters, one or two sentences, up to 4 bullets, a testing line, the work item link.
- Pushes only if you tell it to, with an approval prompt for each push. You open the PR.

## Work files

All state lives in the workspace, outside every git repo, and never leaves the work PC.

```
.work/<id>-<short-name>/
  workitem.md   brief.md   repos.md  spec.md   plan.md       tasks.md
  progress.md   review.md  pr.md     bug.md    findings.md   paused.md
  baseline.md

.work/scope-<short-name>/                scoping: epics.md, stories.md, milestones.md, progress.md,
                                         backlog.csv or published.md
.work/spike-<short-name>/findings.md     spike without a work item
.work/pr-<pr id>/                        first-pass PR review: context.md, threads.md, review.md (drafts), history/
.work/cf-<short-name>/                   /cloudflare: plan.md (Change set, Approval, Status), propose.json, check.json,
                                         findings.md (why mode), result.md (check mode). Workshop keeps the change
                                         set itself in its data folder (cloudflare/changes/).
.work/docs-<short-name>/sources.md       docs lane: claims and their source files
.work/docs-<short-name>/check.md         docs lane: fact-check results
.work/tsd-<short-name>/                  TSD draft: inventory.md (facts), tsd.md, sources.md, check.md,
                                         render/ (one SVG per diagram). /publish copies tsd.md out.
.work/_onboard/<repo>-AGENTS.md          onboard draft when the repo already has a repo guide
                                         (<repo>-AGENTS.local.md when the team committed its own AGENTS.md)
.work/runway.md                          end-of-day note from /shutdown; overwritten daily
.work/_dashboard/                        Dispatch (Workshop's opencode connector): sessions.json (item to session
                                         links), autopilot.json, projects.json, pr-queue.json; never edit
```

`<short-name>` is the first 5 words of the work item title, lowercase, filler words dropped, at most 40 characters.

## GitHub issues

`/start owner/repo#12 <lane>` starts a GitHub issue. `scripts/github/Get-GitHubIssue.ps1` fetches it (GET calls only) and makes it a **local work item** (`L<n>`), so every later command, the dashboard and Dispatch treat it like any other local item. `workitem.md` keeps `- GitHub: owner/repo#12` and the link, so the PR text can say `Fixes owner/repo#12`.

| GitHub | In `workitem.md` |
|---|---|
| Labels `bug`, `story`, `feature`, `epic`, `task` | `Type:` (no label: Issue) |
| Body sections `## Acceptance criteria`, `## Repro steps` | Those sections; the rest is the Description |
| Sub-issue parent | Parents: the Feature |
| Milestone (a major version) | Parents: the Epic |
| Comments | Comments |

A bare `#12` works with the repo folder as the third argument: `/start #12 feature web`. The token comes from `GITHUB_PAT`, `GH_TOKEN` or `GITHUB_TOKEN`; else, when Workshop runs here with its GitHub connector on, the reads go through Workshop and the token stays in its secret store (on a Mac, the Keychain: `workshop secret set github-pat --expires <date>`, then Settings, GitHub, Token secret); else `gh auth token`. `GITHUB_API_URL` points at GitHub Enterprise Server.

## Reviewing teammates' PRs

`/pr-review <PR link>` (agent: **pr-reviewer**) does a first pass on someone else's Azure DevOps pull request, so your own review starts from a short list instead of a blank diff. Dispatch has the same thing under **PR reviews**, with your review queue next to it.

1. `scripts/ado/Get-PullRequest.ps1` reads the PR, its linked work items, and its comment threads (GET calls only), finds the repo among your workspace folders, and fetches the PR's branches into private refs (`refs/eng-agents/pr/<id>/source` and `/target`). Nothing is checked out: your working tree and branches stay as they are. A PR from a fork is read from ADO's merge ref.
2. The agent reads the diff and, where it needs more, whole files at the PR's commit with `git show`, plus your repo guide. Pass 1 checks the linked acceptance criteria; pass 2 looks for real problems (correctness, security, contracts, error handling, data, patterns, tests, build, leftovers). It skips anything already raised on the PR.
3. It writes `.work/pr-<id>/review.md`: a recommendation, a risk level, and numbered draft comments (file, line, severity `blocking` / `should-fix` / `optional`, why, and the comment as you would post it).

**GitHub PRs** work the same way: paste a `.../pull/<number>` link and `scripts/github/Get-GitHubPullRequest.ps1` does step 1 (it fetches `refs/pull/<number>/head`, so forks work too, and lists the issues the PR closes as its linked work items). It needs a GitHub token (`GITHUB_PAT`, `GH_TOKEN`, `GITHUB_TOKEN`, Workshop's GitHub connector, or `gh auth login`).

**It never posts.** No comments, votes, approvals, or rejections. The agent cannot check out, fetch, push, or make web requests. You read the drafts, edit them, and post the ones you agree with.

Running it again after the author pushes refreshes `context.md` and `threads.md` and moves the old review to `history/`. On the same commit it stops and says so; add `again` to review it anyway.

The PAT needs **Code (Read)** and **Work Items (Read)**. The repo must be cloned in the workspace; if it is not, the command names the repo and its clone URL.

## Prepping a 1:1

`/one-on-one <path to packet.md>` (agent: **people-prep**) drafts talking points for a 1:1 with someone on your team. You normally run it from the 1:1 tab in Workshop's People (**Draft talking points**), which writes the packet and reads the draft back. With a name instead (`/one-on-one Sam`), it reads the same facts from Workshop's MCP tools (Workshop 1.27.0, with People switched on for AI: `workshop mcp access people on`) and replies with the draft in chat.

1. People gathers what Tasks, its own receipts and notes, and Builds (work delegated to the person) know about the person since your last 1:1 and saves it as `packet.md` in Workshop's working folder (`<dataDir>/.scratch/opencode/oneonones/<person>-<date>/`, removed 7 days after it last changed; `~/.workshop/data/_connectors/opencode/oneonones/` before Workshop's opencode connector 1.18.0). It leaves out the person's name, and concerns from receipts unless you ask for them on that run. Nothing goes in the workspace or `.work`.
2. The agent reads only that file and writes `draft.md` next to it from `templates/one-on-one.md`: wins to recognize, follow-ups from last time, blockers to ask about, growth topics, and 3 questions to ask.

**It drafts only.** It never rates, ranks or judges the person, and it never adds facts that are not in the packet. It can edit nothing but that `draft.md`, runs no shell commands except listing the packet's folder, and makes no web requests.

## The hub

`/hub <path to request.md>` (agent: **hub**) handles one message typed into the hub on Workshop's Dispatch page. You normally never type it: Dispatch writes the request and reads the result.

1. Dispatch saves your message, with today's date, your people directory (people and groups, with ids and @handles) and your Tasks list names and your team's ADO area paths (the `Team areas` section), as `request.md` in Workshop's working folder (`<dataDir>/.scratch/opencode/hub/<id>/`, removed 7 days after it last changed; `~/.workshop/data/_connectors/opencode/hub/` before connector 1.18.0). Nothing goes in the workspace or `.work`.
2. The agent writes `route.json` next to it: captures (tasks in Tasks, receipts, notes) that you accept in Dispatch, with people and groups named by their directory ids, a question, an app to open, a suggested action, or a clarifying question such as which product you mean.
3. For a question it goes on to answer. It finds the product in the repo map (Products, "Also called", Glossary), reads that repo's guide, confirms in the code, and writes `answer.md`: the answer first, then Confirmed lines with file and line, Suspected lines, and a confidence. "Where was I" questions read `.work/runway.md` and the item's files.

**It changes nothing.** It can write only those two files, runs only read-only commands, makes no web requests, and never assigns, creates or changes anything in Azure DevOps or git. A suggested action (for example a spike) is a button you click in Dispatch, with its own confirm. The session shows in Dispatch, so you can follow it or reply.

The repo map is what makes "what version of .NET is the portal on" work: keep each product's "Also called" names and the Glossary current.

## Shared repos

- Consumers reference shared code by relative path, so one flat clone in the workspace satisfies all of them. Duplicate clones drift apart.
- The repo map records which repos depend on each shared repo. `repos.md`, the plan, and tasks put shared repos first.
- `/review` runs tests in every repo in `repos.md`. Add any other consumer that could break so its tests run too.
- If a shared repo is consumed as a published package instead, the plan needs a version bump task. Note that in the repo map.
- Relative-path consumers always point at the main clone, even when a shared repo's work happens in a worktree (below).

## Worktrees and parallel work

`/start` never switches a busy repo (uncommitted changes, or on another item's `dev/` branch). It makes a git worktree for it instead, at `.worktrees/<work folder>/<repo>` in the workspace, with `New-Worktree.ps1`, and writes that in the repo's **Path** column in `repos.md`. `/resume` does the same for a paused item whose repo got busy. From then on every command runs git, builds, tests and edits for that repo in its Path, and reads the repo guide from the repo folder (core `guides/pipeline.md`, Where the work happens).

- A worktree shares the repo's branches and commits: you can push, diff and review the branch from the repo folder too.
- Two items on the same repo can now build at once (Workshop's autopilot runs up to 5, 2 by default). Since Core 4.9.0 every build gets its own worktree by default (factory `worktrees: always`), so builds never share a folder.
- Workshop's Builds removes an item's worktrees when you remove the item (`git worktree remove`, never forced; one with uncommitted changes is kept). By hand: `git -C <repo> worktree remove .worktrees/<folder>/<repo>` from the workspace root.
- Dot folders are never listed as repos, so `.worktrees` does not show up in the repo list.

## Observations

Agents log what they notice out of scope (a bug next door, debt, missing docs or tests, an idea) with `Add-Observation.ps1` into `.work/observations.md`, at most 3 per command, and keep going without asking (core rule 5). Workshop's Builds shows them in its Inbox under **Noticed**: start one as a Quick change, send it to Tasks, or dismiss it.

## Review by exception (quick lane)

With Workshop's hands-off Quick changes on, autopilot builds a Quick change end to end: `/quick <id> auto`, then `/approve <id> quick auto`, which approves `quick.md` only when it is clean (unedited draft, no open questions, at most 3 assumptions, at most 3 tasks). A plan that is not clean stops for you like any other gate. The rest is the usual build, review and PR text; nothing is pushed, so you still read the diff before it ships.

## The software factory (Core 4.9.0)

With Workshop, you touch a work item twice: you **approve the plan** and you **publish the PR**. In between, autopilot runs the tasks, the review, any fix tasks, the UI checks and the PR text on its own.

- **Factory settings** (`.work/factory.json`, written by Workshop's Settings, Factory) set the task size cap (6 files, tests not counted), the quick lane cap (3 tasks), the retry limit (3), which review findings become fix tasks (Blockers and Should fix), review rounds (2), UI checks and worktrees. Missing file: those defaults.
- **Lighter checks.** `/do-task` runs only its verify command (plus a full check on the last task); `/review` runs the full build and tests once, and `/pr` once more after catching up with the base.
- **Catch up with the base.** `/review` and `/pr` rebase each branch on its base. A conflict becomes a fix task at review, or a stop at `/pr`.
- **UI checks.** Fill the repo guide's `## UI checks` table (start command, URL, pages, UI file patterns). `/start` screenshots the pages before the work, `/review` after it, with `Test-Ui.ps1` (Playwright, headless). Problems (load errors, console errors, failed requests, new accessibility problems) are Blockers; pages that changed are listed for you. No table, no Playwright or an app that cannot start locally: skipped, never a stop.
- **Knowledge gaps.** An agent missing a fact logs it with `Add-Gap.ps1` and keeps going on a safe assumption. Workshop shows it as a Teach card; your answer runs `/teach G<n> <answer>`, which writes it to the product note, handbook or repo guide and closes the gap.
- **Run retro.** `/pr` runs `Find-Repeats.ps1`: a review finding or a gap that comes back in 3 items becomes one suggestion in Notes' review list.

## End of day

`/shutdown` (planner) offloads your head before you log off.

- Reads `git status` and `git diff` in every repo and the last `progress.md` entry of every item, without narrating.
- Asks one question: the first thing tomorrow, and anything else lingering.
- Writes `.work/runway.md` (overwritten daily): **Current State** (two sentences), **Tomorrow's Ignition** (the smallest first step, usually an exact command), **Open Loops** (your brain dump, plus loops from yesterday you did not drop, plus any blocked task), and a snapshot of repos and items.
- Commits, stashes, and pushes nothing. If a repo has uncommitted work it says so and points to `/pause <id>` for a WIP commit.

Next morning, `/status` with no id starts with the runway.

## Pausing and resuming

`/pause <id> [reason]` when you drop an item for a while.

- Writes `paused.md`: phase, tasks done, the task in progress and what is left of it, what it is waiting on, and the next command.
- For uncommitted changes it asks one question: commit as `WIP <id>: ...` (frees the repo) or leave them. Nothing is stashed or discarded.
- While paused, agents refuse other pipeline commands on the item except `/status` and `/resume`.

`/resume <id>` first prints the brief (if the item has one) and the last `progress.md` entry. Then it switches each repo back to the item's branch (asking first if a repo is on another item's branch), warns if `main` has moved, marks `paused.md` as `RESUMED`, and gives the next command. A half-done task continues from the "Work in progress" notes. Squash WIP commits when merging if your team prefers clean history.

## Dashboard

Dispatch, the Agents app in [Workshop](https://github.com/adavidson21/workshop), is the live UI for this pipeline: every item in `.work`, where it stands, the agents working on it, and one button per step. It runs in Workshop on your computer, through Workshop's opencode connector, and replaced the live dashboard that used to run from eng-agents (Core 2.11.0). To set it up, see Dispatch in Workshop's README.

- `/dashboard` opens Dispatch in your browser. `/dashboard <id>` opens it at that item.
- It starts nothing. If Workshop is not running, it says so (start it with `workshop up`, or Workshop in the Start menu) and stops.
- `/status [id]` answers the same question in the terminal.

Where `/dashboard` opens Dispatch: the site Workshop names itself (its `GET /api/health` answer since agent 1.5.0, else the first https site in its `config.json`), or Workshop on this computer (`http://127.0.0.1:<port>/`, port from Workshop's `config.json`) when Workshop is in work mode. Tandem names no website itself. To use another address, set Workshop's address in `config.json`:

```json
{
  "dispatch": { "url": "https://workshop.example.com" }
}
```

Dispatch keeps its own state next to `.work`: `.work\_dashboard\` (item to session links, autopilot, projects, the PR review queue). What Dispatch does, and the full list of its actions, is in Workshop's `connectors/opencode/README.md`.

### Autopilot

Autopilot runs the build half of an item for you, so your only stops are approving the plan and opening the PR. It runs in Dispatch (Workshop's opencode connector), which sends each step below to opencode.

| Button | Shows when | What it does |
|---|---|---|
| **Approve and build** | `plan.md` or `bug.md` is waiting for approval | Runs `/approve <id> plan` (or `bug`), then everything below. Clicking it is your approval. |
| **Build with autopilot** | The plan or bug analysis is already approved | Runs everything below from wherever the item is. |
| **Stop after this step** | Autopilot is running | The current step finishes. Nothing runs after it. |
| **Resume** | Autopilot is waiting for you | Re-reads `.work` and runs the next step. |

Each step runs in a **new session**, so every step starts with a clear context:

```
/spec <id> tasks auto       only when tasks.md is missing (older feature items; /spec and /bug already write it)
/do-task <id> <n>           once per open task, in order
/review <id> auto           Blocker findings become fix tasks without asking, then back to /do-task
/pr <id>                    PR text in pr.md, then autopilot finishes. It never pushes.
```

The next step comes from the same rules as the "Next" line, read fresh from disk after every step. Commits happen inside `/do-task` as usual.

Autopilot **waits for you** (the item turns amber and moves to "Needs you") when:

- A step ends without moving the item forward, for example the agent asked you something in its reply instead of finishing. **Reply to the agent** and autopilot carries on when that turn ends, or fix it yourself and click **Resume**.
- A task is blocked (verify failed 3 times), a step fails, or you press **Stop** on the agent.
- The review is still not READY after **2 fix rounds**. The third review runs without `auto`, so it asks you which findings to fix.
- The item is paused.

Permission prompts and agent questions do **not** stop autopilot. The step waits for your answer in Dispatch, then continues.

While autopilot runs an item, that item's Run buttons are off, so two agents never work on it at once.

State is kept in `.work\_dashboard\autopilot.json`. If Workshop restarts mid-run, the item says so. Click **Resume**.

## Repo guides, team guides, and memory

Agents learn a repo from three places, read in this order:

| Source | Where | Written by |
|---|---|---|
| Repo guide | `<repo>\AGENTS.local.md` if it exists, otherwise `<repo>\AGENTS.md`. Never committed. | `/onboard-repo`, then you |
| Team guides | Committed `CLAUDE.md` and similar files listed in the repo guide's "Team guides" table | Your team |
| Repo memory | The repo guide's `## Remembered` section | `/memory <rule>` |

Plus **global memory** in `%USERPROFILE%\.config\eng-agents\memory.md` (`/memory -global <rule>`), loaded in every session. The repo guide wins over a team guide, and repo memory wins over global memory.

**Knowledge** (Core 4.7.0, Workshop `docs/knowledge.md`): Workshop keeps products, the glossary and owners in Settings, product notes and the team handbook in Notes, and writes the repo map from them. Agents read all of it for one product with `scripts/notes/Get-Knowledge.ps1 -Product <name>`.

**Product notes** hold what the code cannot tell agents about a product (business rules, gotchas, who to ask, decisions): one note per product in Workshop's Notes app, `<Workshop data folder>/notes/products/<product>.md` (`folio/products/` before Workshop renamed the folder). Agents read the note of each product the work touches (`scripts/notes/Get-ProductNote.ps1`) and add facts they confirm (`scripts/notes/Set-ProductNote.ps1`: one line at a time, with its date and source, keeping the earlier version in Notes' History). Notes marks a note **Changed by Tandem** until you click **Mark reviewed**. A fact that would still be true if the code were rewritten goes in the product note; a fact about one codebase stays in that repo guide. `/product-notes add <product> <fact>` saves one yourself, `/onboard-repo` starts a missing note, and `/product-notes move` moves product facts out of repo guides. Without Workshop, or with Notes switched off, agents skip product notes.

- `/memory <rule>` uses the repo you are working in, or asks. `/memory <repo> <rule>` names it. `/memory -list` shows everything saved.
- It checks for a duplicate or contradicting line first, and offers to fix a wrong command or path in the repo guide instead of adding a memory line.
- Run it in the session where the rule came up, so "remember that" can be resolved to the real thing.
- Edit or delete memory lines by hand any time. Re-running `/onboard-repo` keeps the `## Remembered` section.

## Retros

`/retro <id>` (writer) after an item's review: it reads every review round, the blocked and failed entries in `progress.md`, and gates you edited, then writes `retro.md` with what caused rework and at most 5 candidate rules. Each rule names the finding it would have prevented and comes with the exact `/memory` line to save it (repo, `-global` or `-product`, by the split rule). It then shows the rules as a numbered checklist and saves only the ones you pick, the way `/memory` does (`auto` saves nothing). It lists existing rules that were broken instead of repeating them. Problems with the pipeline itself go in a separate "For Tandem itself" list.

`/retro --since yyyy-MM-dd` looks across items with `scripts/stats/Get-ReviewFindings.ps1`: a repo and category that showed up in 2 or more items is a repeating pattern, and gets one proposed rule (or a clearer wording for a rule that keeps being broken). It writes `.work/_retro/<date>.md`.

`/pr` reminds you to run `/retro` once the PR is merged, and `/shutdown` adds a loop for items that reached `/pr` today without one.

## Measuring the pipeline

`/stats [--since yyyy-MM-dd]` (planner, read-only) runs `scripts/stats/Get-PipelineStats.ps1` over every work item in `.work` and prints:

- Days from `/start` to `/pr`, review rounds, and how often an item needs a second review.
- Questions asked versus assumptions written.
- `/do-task` verify failure rate, and full-suite failures caught before review.
- Tasks added after the first task list (mostly review fixes) and review findings by severity.
- Per gate: approvals, how many were approved as written versus edited first, and the as-written rate.

It reads the `- Stats:` lines commands add to `progress.md` (Core 2.22.0+), the `Status:` and verdict lines, and `tasks.md`. Older items still show, with `n/a` where the data was never written. `-AsJson` prints the same data for Workshop's Dispatch.

Workshop shows the same numbers in Builds' **Health > Tandem**, with repeating review findings, your latest eval results and setup checks (Workshop's `docs/tandem-health.md`). Workshop computes them with its own port of these scripts; `Test-HealthFormat.ps1` (in CI) checks both read Workshop's example workspace the same way.

Read it after about 10 items. A gate approved as written almost every time, with no rise in review problems, is a candidate for the small lane or for merging. A rising second-review rate means problems are found late.

## Recovering from problems

| Situation | What to do |
|---|---|
| A session went off the rails | Close it, start a new one, run `/status <id>`. State is on disk. |
| Autopilot keeps stopping on the same task | Read the agent's last reply and the blocked entry in `progress.md`. Split the task or fix the plan, then click **Resume**. |
| Lost your terminals (restart, crash) | Start Workshop and run `/dashboard` to open Dispatch: each item reopens its session. Without Workshop, `/status` lists every item and its next command. |
| A task is marked done but is wrong | Uncheck it in `tasks.md`, revert the commit yourself if needed (`git -C <repo> revert <sha>`), re-run `/do-task`. |
| A task keeps failing | Read the blocked entry in `progress.md`. Usually the task is too big or the pattern file is wrong. Split the task or fix the plan. |
| The plan was wrong after tasks started | Edit `plan.md` and `tasks.md` by hand. Add new tasks at the end; do not renumber finished ones. |
| Work item scope changed | Update `workitem.md`, set `spec.md` back to DRAFT, re-run `/spec`, then re-plan. |
| Abandon an item | In Dispatch, click **Abandon** on its card. Otherwise delete its `.work` folder yourself. Delete its branches yourself either way. |

## Tuning when the model struggles

| Symptom | Fix |
|---|---|
| Task fails or wanders | Split it into smaller tasks. |
| Ignores a convention | `/memory <rule>` saves it to that repo's guide; `/memory -global <rule>` saves it for every repo. Rules said in chat do not carry over. |
| Claims done without proof | Verify output must be in `progress.md`. Re-run `/do-task` and point at the missing evidence. |
| Asks too many questions | Answer them in `spec.md` directly, then re-run the next command. |
| Plans touch the wrong repo or order | Fix the repo map. |
| A TSD diagram keeps failing to render | Fix the block by hand using "Common errors" in `templates/tsd-diagrams.md`, then run `Test-Mermaid.ps1` yourself. |
| A TSD draws things that do not exist | Check `inventory.md` for the bad row and its source. Fix or delete it, then re-run `/tsd` and choose update. |

## Scripting with `opencode run`

Use the interactive window for real work. In testing, `opencode run "/spec 12345"` did not always expand the slash command (the model had to find the command file itself), and the question tool was unavailable, so questions came back as plain text. Use `opencode run --command spec "12345 auto"` instead: `--command` runs the command file directly, and the rest is its arguments.

**`auto` mode.** `/spec`, `/bug`, `/do-task` and `/review` take `auto` as their last argument (`/do-task <id> <n> auto`). In `auto` nobody is watching: the command never asks or waits. Planning commands write what they would have asked as assumptions; `/do-task` stops and logs the task as blocked instead of asking. Autopilot and the evals use it.

**Evals.** [`evals/`](../evals/README.md) runs commands with a real model against a made-up workspace and grades the results with file and git checks: `./evals/Invoke-Evals.ps1` after `./install.ps1`. Run it before a release and compare with the last results file.
