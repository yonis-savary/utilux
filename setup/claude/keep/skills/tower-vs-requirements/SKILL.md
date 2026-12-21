---
name: tower-vs-requirements
description: >-
  Blocking CHECK of the need of a ticket, before it is saved in Tower: a context-free
  subagent compares the draft of the need page (A) with the raw sources (Jira ticket,
  comments, attachments, sprint pages) and returns the contradictions, gaps and
  ambiguities; the next step waits until each one is settled or accepted by the user.
  Step I of `tower-ticket`. Argument: a ticket key (`/tower-vs-requirements SCRUM-123`). Use
  when the user invokes `/tower-vs-requirements`, once the need of a ticket has been read and
  summed up, before writing it in Tower, or on "challenge le besoin", "vérifie qu'on a
  bien compris le ticket", "il manque quoi dans le besoin ?".
---

# CHECK: the need against its sources

Step I of `tower-ticket`. Follow the protocol of `~/.claude/skills/tower-ticket/check.md`,
with the inputs and the grid below.

## Inputs

There is no (C) yet: the reference is the raw material the need was read from.

- **Reference**, in `<scratchpad>/tower-ticket/<key>/sources/`:
  - `ticket.md`: the ticket as `get_jira_issue` returns it, description and comments;
  - the text of the attachments that hold specifications (`get_jira_attachment`), one
    file each, and the images as they are;
  - the sprint pages read to write the need, one file each.
- **Work checked**: the draft of (A), `<scratchpad>/tower-ticket/<key>/requirements.md`.
  Without a draft, write it first (step I of `tower-ticket`). When (A) already exists in
  Tower and no draft is on disk, check the page itself.

## Grid

```markdown
1. Every requirement of the sources is in the need: each acceptance criterion, each rule stated in the description or settled in a comment. A later comment overrides an earlier one: the need must follow the latest decision.
2. Every rule of the need has a source, and the source says it. A rule the sources do not state is a gap, even if it sounds sensible.
3. The sources contradict each other (description against a comment, a comment against an attachment) and the need picks a side without saying so.
4. A term of the need or of the sources admits several readings (which users, which documents, which dates, which amounts, "always", "by default").
5. The cases the need leaves out: empty or missing data, errors and refusals, rights and roles, existing data and migration, limits (sizes, quantities), what happens to records created before the change.
6. The scope: what the need covers that the ticket does not ask for, and what the ticket asks for that the need puts out of scope.
```
