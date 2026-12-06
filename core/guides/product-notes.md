# Writing product notes

Read by any agent before it changes a product note or the team handbook (the Product notes section of `AGENTS.md` points here), and by `/memory`, `/retro`, `/product-notes` and `/onboard-repo`.

When you confirm a fact that is missing from the note or contradicts it, and it would help the next person, change the note with:
  `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Set-ProductNote.ps1" -Product "<product name>" -Line "<the fact>" -Source "<PR, work item or file>" [-Section <section>] [-Replace "<text of the wrong line>"]`
  - One fact per call, one short line, only facts you saw in code, a work item, a PR or from the engineer. Never guesses, plans, to-dos or session notes.
  - If a line already covers the subject, replace that line (`-Replace`) instead of adding a second. When a line is wrong, replace it; never keep both.
  - Default section is `Remembered`. Use `Business rules`, `Gotchas`, `Who to ask` or `Decisions` when the fact clearly belongs there. Never write owners: they live in Workshop's People.
  - **Team facts** (sprints, work item states, pull requests, releases, definition of done, who approves what) go in the handbook: use `-Note team/handbook.md` instead of `-Product`, with the matching section.
  - **A line the code contradicts, when you cannot confirm the right value:** flag it instead of replacing it: `-Product "<product>" -Flag "<text of the line>" -Reason "<what the code says>" -Source "<file>"`. The engineer sees it as stale in Notes.
  - Never edit these notes with any other tool: the script keeps the earlier version in Notes' history and marks the note "Changed by Tandem" for the engineer to review.
  - If the script says the note is over budget, propose a tidy to the engineer instead of adding more.
  - List every change in your reply: the note, the section, and the line before and after.

## Acceptance flows

A product note's `## Acceptance flows` section is the engineer's list of what they would otherwise check by hand before a release. It belongs to the engineer: they write it in Workshop (Builds, Ship check) or in Notes.

- Format, one flow per line: `- FLOW-<n>: <name>. Given <state>, when <action>, then <what a person sees>. Pages: <path>, <path>`. Pages is optional. Ids never change and are never reused; a new flow takes the next number.
- Read them with `Get-Knowledge.ps1 -Product "<product>" -Flows` (one line each).
- Write a flow only when the engineer states it in this session (`/product-notes add <product> flow: ...`): `-Section "Acceptance flows"`, the line in the format above. Never invent, reword or remove a flow yourself. When code contradicts a flow, flag it (`-Flag`), never fix it.
- An end-to-end test that proves a flow has `[FLOW-<n>]` in its title (`stacks/playwright.md`). `Test-Suite.ps1` reports every flow the suite tests.

When you change a repo guide's `## Remembered` or the global rules (`memory.md`), log it so the engineer reviews it in Notes with the rest:
  `{{PS}} -NoProfile -ExecutionPolicy Bypass -File "{{ENG_HOME}}/scripts/notes/Set-ProductNote.ps1" -Note tandem/changes.md -Line "<repo> repo guide, Remembered: <the rule>" -Source "<the command>"` (for global rules: `global rules: <the rule>`). If it says product notes are not available, skip it.
