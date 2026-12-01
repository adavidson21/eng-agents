# Personal onboarding

Your personal layer says how *you* like the agents to work. It never contains company names, and it never goes in this repo, which is public.

**Where it lives:** `~/.config/eng-agents/personal/` (`%USERPROFILE%\.config\eng-agents\personal\` on Windows). `install.ps1` uses it whenever it has an `AGENTS.md`. With [Workshop](https://github.com/adavidson21/workshop), its installer creates that folder with a starter `AGENTS.md` (notes only, so it adds nothing until you write rules). In Workshop, Chat, **How to use it on your repos** walks through all of this.

You need git, [opencode](https://opencode.ai), and PowerShell (built in on Windows; install PowerShell 7 as `pwsh` on Mac or Linux). Workshop's installer installs all three.

| File (in your personal folder) | | What it does |
|---|---|---|
| `AGENTS.md` | **Required** | Your rules, added to every session after Core |
| `commands/<name>.md` | Optional | Extra slash commands, or a replacement for a Core command |
| `agents/<name>.md` | Optional | Replace a Core agent (for example to pick a model) |
| `templates/<name>.md` | Optional | Replace a Core template |
| `permissions/guards.json` | Optional | Shell commands that ask or never run, for every agent |
| `opencode.json` | Optional | Other opencode settings merged over Core |

What else you can change: [customization guide](customization.md#personal).

## 1. Create the folder

Skip this if Workshop's installer made it.

```bash
mkdir -p ~/.config/eng-agents/personal
```

Want it in git, to share across your computers? Make the folder a clone of a **private** repo of your own. Another option is a private fork of eng-agents with your rules in its `personal/` folder; install then picks it up when `~/.config/eng-agents/personal/AGENTS.md` does not exist, or pass `-Personal <folder>`. Never push personal rules to the public eng-agents.

## 2. Write your rules

Create `AGENTS.md` in your personal folder. Short bullets under a few headings, one idea per bullet, written as instructions. Start from this:

```markdown
## How to talk to me
- Be concise and direct. Short answers unless I ask for detail.
- If you are not confident, say so before answering.
- Ask a clarifying question instead of guessing.

## Code preferences
- Prefer clear names over comments. Comment only to explain why.
- Prefer small methods with early returns over deep nesting.
- Do not add NuGet or npm packages without asking me first.

## Workflow
- Commit after each passing task. I approve each commit.
- A task changes at most 3 files.

## Writing (docs and PR text)
- PR descriptions stay under 10 lines.
- Use a professional, neutral tone in anything a teammate will read.
```

More ideas: words or punctuation to avoid; "End every reply with the exact next command to run"; "Never commit. Stage the files and tell me the commit message"; "Show me the failing test output before you implement." Rules for a single agent go under a heading like `## When you are the implementer` (examples in [personal/TODO.md](../personal/TODO.md#rules-for-one-agent)).

Text inside `<!-- -->` is stripped on install, so use it for notes to yourself.

## 3. Optional: commands, overrides, permissions

**Command.** `commands/<name>.md` in your personal folder. The file name becomes the command. Use `agent: planner` for read-only commands so they cannot change code.

```markdown
---
description: "Summarize this week's work. Usage: /weekly"
agent: planner
---

Summarize this week's work. Do not change any files.

1. Read every `.work/*/progress.md` entry from the last 7 days.
2. Reply with one line per work item: id, short name, what got done, what is next.
```

**Agent or template override.** Copy the Core file into `agents/` or `templates/` in your personal folder and edit the copy, for example to add a `model:` line to the implementer. An override replaces the whole file, so you stop getting Core updates for it. Prefer a rule in `personal/AGENTS.md` when one will do.

```bash
mkdir -p ~/.config/eng-agents/personal/agents
cp core/agents/implementer.md ~/.config/eng-agents/personal/agents/implementer.md
```

**Permissions.** Shell commands are allowed unless Core's `guards.json` asks about or denies them. To change one, put only that key in `permissions/guards.json` in your personal folder:

```json
{
  "Stop-Process *": "allow",
  "terraform apply*": "ask"
}
```

Install merges it into Core's guards and copies the result into every agent and `opencode.json`. How it works: [customization guide](customization.md#permissions).

## 4. Install and check

From your eng-agents clone (with Workshop, running its installer again does the same):

```bash
pwsh ./install.ps1 -DryRun
pwsh ./install.ps1
```

- The `Layers :` line lists **Personal**.
- No warning about `TODO(you)`.
- In opencode, ask: "What does the Personal section of your instructions say?"
- With Workshop installed and started once (its agent token exists), install adds an MCP server `workshop` to `opencode.json`. While Workshop runs, `opencode mcp list` shows it connected. `-NoWorkshopMcp` leaves it out.
- With Node installed, install adds Tandem's own MCP server `tandem` (repo, checks, UI and test tools). `opencode mcp list` shows it connected. `-NoTandemMcp` leaves it out; `-PlaywrightMcp` adds Microsoft's Playwright MCP server too (npx fetches it on first start).

On Windows, run `.\install.ps1` instead. Never run it with `sudo` (it refuses to run as root).

## 5. Keep it backed up

If your personal folder is a clone of a private repo, commit and push it. Never send personal rules to eng-agents.

Next: [Company onboarding](onboarding-company.md).
