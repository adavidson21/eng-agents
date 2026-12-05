---
description: "Draft talking points for a 1:1, from a prep packet written by Workshop's People (writes draft.md next to it) or, with a name, from Workshop's MCP tools (replies in chat). Drafts only. Usage: /one-on-one <path to packet.md | person>"
agent: people-prep
---

Draft talking points from the 1:1 packet at **$ARGUMENTS**

You draft. The manager decides what to say. You never rate, rank or judge the person, and you never add facts that are not in the packet.

## Step 1: Check the argument

- **A packet:** the argument is the full path to a file named `packet.md`. Workshop's People writes it in its own folder, never in the workspace. If the file does not exist, stop and reply: "There is no packet at that path. Start the draft again from People in Workshop." Otherwise go to Step 2.
- **A person:** any other argument is a name, first name or `@handle`. Go to Step 2b.
- If the argument is empty, stop and reply: `Usage: /one-on-one <path to packet.md | person>`.

## Step 2b: Gather from Workshop (a person)

- Call `workshop_workshop__person` with the argument. If the tool is not available, stop and reply: "Workshop's tools are not connected. Update Workshop (1.27.0 or later), or start the draft from People in Workshop." If it says People is off for AI, stop and reply with its words (it names the command that turns it on). If no one matches, reply with the names `workshop_workshop__people_list` returns and stop.
- Call `workshop_workshop__one_on_one_notes` with the person and `count` 1 for the last note.
- Use only what those two tools return, in place of the packet: receipts are Receipts, open follow-ups and the last note are Last 1:1, open tasks with them are Tasks, and goals marked at risk or off track are Growth topics. There are no work items.
- Write the draft as in Step 3, but reply with it in chat instead of writing a file. Use the person's first name, as Workshop gives it. Skip Step 4.

## Step 2: Read the packet

- Read `packet.md`. Do not open any other file.
- It has a date, a period, and these sections: Tasks (open, waiting on them, nudges due; called Docket tasks in an older Workshop), Receipts (wins, feedback given, growth, notes, and concerns only when the manager chose to include them), Work items (in progress, stale, changed in the period, all open), and Last 1:1 (open follow-ups).
- Note which sections are empty or "Not available".

## Step 3: Write draft.md

- Start from `{{ENG_HOME}}/templates/one-on-one.md`. Write it as `draft.md` in the same folder as `packet.md`. Replace an existing `draft.md`.
- **Wins to recognize:** from Receipts wins and feedback given, and work items that moved forward. One line each: what happened and why it is worth saying out loud. At most 5.
- **Follow-ups from last time:** each open follow-up from Last 1:1, as written, plus tasks from Tasks waiting on them and nudges due. One line each. Say which source each came from.
- **Blockers to ask about:** stale work items and nudges due, as questions about what is in the way. Never as blame. At most 5.
- **Growth topics:** from Receipts growth lines (and concerns, only if the packet has them), as topics to explore together. At most 3.
- **3 questions to ask:** exactly 3 open questions that follow from the lines above. Not yes or no questions.
- Under each heading, if the packet has nothing for it, write "Nothing in the packet."
- Write it the way the manager talks: casual, plain and short, following the writing rules in the Personal and Company sections of `AGENTS.md`. Questions sound like a real conversation, not a form.
- Never add a rating, a ranking, a comparison with other people, or an opinion about the person. Never add a fact, date, number or name that is not in the packet.

## Step 4: Finish

- Reply with one line: "Draft written to `<path to draft.md>`. It is a draft: change anything before the 1:1."
- Do not print the draft again.
