---
name: tower-sprint
description: >-
  Attaches the conversation to a Tower sprint, read through the Tower MCP: the agent
  learns what the sprint holds (tasks, links, documentation pages, diagrams) without
  reading it all, opens a page or a diagram only when the work needs it, keeps the
  sprint's requirements in view while developing, and at the end proposes to enrich
  the sprint's documentation and diagrams with what it learned, each write confirmed
  by the user. Argument: the sprint's name or id (`/tower-sprint Sprint 12`),
  otherwise the active sprint. Use when the user invokes `/tower-sprint`, or says
  "rattache-toi à ce sprint Tower", "rattache-toi au sprint 12", "prends le contexte
  du sprint", "travaille avec le sprint Tower".
---

# Attached to a Tower sprint

A sprint in Tower gathers what a development needs to know: its tasks, the tickets
behind them, documentation pages, diagrams and links. Attached to it, the agent works
with that context at hand, and gives back to it what the development taught.

**Lazy by default.** Attaching reads the sprint's index, not its content: what exists,
under which title, with which id. A page, a diagram or a ticket is opened only when
the work at hand needs it. The agent must never forget that the rest is there and
available: before deciding something the sprint may already answer, it checks the
index.

Every Tower tool whose description starts with [write] changes shared data: show what
it will write and get the user's yes before calling it.

## 1. Find the sprint

- `list_sprints`, then pick the sprint named in the argument (name or id, case and
  spacing ignored). Without an argument, the `active` sprint; several active ones, or
  no match: list the candidates and ask.
- A `closed` sprint can be read, but its links no longer change: say so, the
  enrichment of step 4 then only edits existing pages and diagrams.

## 2. Build the index, nothing more

From the `list_sprints` answer and one `list_tasks` call (tasks whose `sprint` is the
sprint's id):

- **Tasks:** id, title, status, and the key of their Jira issue (`jira_key`) when there is one. Read the descriptions
  already returned, they are short; do not fetch the tickets yet.
- **Documentation pages:** `doc_pages`, each with its `page` id and title. Not read.
- **Diagrams:** `diagrams`, each with its `diagram` id and title. Not read.
- **Links:** `links`, URL and label. Not opened.
- **Specifications:** a page titled `<key> — Requirements` and a diagram titled
  `<key> — Architecture` form the specification of that ticket, written by the
  `tower-ticket` process. Pair them with the task carrying the key, and say in the
  index which tickets have them.

Show the user the index in a few lines: the sprint, its state, its tasks grouped by
status, then the titles of its pages, diagrams and links. End with one sentence on what
seems to be the sprint's goal, and ask what to work on if the request does not say.

Keep the index in mind for the whole conversation. After a context compaction, if the
index is no longer known exactly, rebuild it with these same two calls.

## 3. Work with the sprint

Open a piece of the sprint when, and only when, it bears on the work at hand:

| Need | Tool |
| --- | --- |
| The specification of the ticket being worked on | `get_doc_page` of `<key> — Requirements` and `get_diagram` of `<key> — Architecture`: read both before changing anything for that ticket |
| A page whose title matches the area being changed | `get_doc_page` (its sub-pages: `list_doc_pages`, then `get_doc_page`) |
| A diagram of the journey or model being changed | `get_diagram` (`get_diagram_format` to read its node types) |
| The requirements of a task | `get_jira_issue` with the task's `jira_key` |
| What happened on a task | `list_task_history` |
| Something the index does not show | `search_workspace` |

- Say in one line what you open and why ("j'ouvre le diagramme « Envoi de facture »
  : le formulaire que je modifie y est décrit").
- What you read prevails over a guess: a rule written in a page or a result expected
  in a diagram is a requirement. When the code or the request contradicts it, point
  it out to the user rather than settle it alone.
- Note as you go what the sprint does not say yet: a business rule found in the code,
  an edge case met, a decision taken with the user, a diagram that no longer matches
  the screen. These notes feed step 4.

## 4. Give back to the sprint

At the end of a piece of work, or when the user asks, propose the enrichments drawn
from the notes. Each one names its target and shows its content before any write:

- **An existing page:** `get_doc_page` for its current version, then `edit_doc_page`
  with the passages to replace, or `update_doc_page`. Show the passages before and
  after.
- **An existing diagram:** `get_diagram` for its version and content, then
  `update_diagram` with the whole content. Describe the nodes and edges added or
  changed rather than dumping the JSON.
- **A new page or diagram:** `create_doc_page` or `create_diagram`, then link it to the
  sprint with `add_sprint_doc_page` or `add_sprint_diagram`, so the next agent attached
  to the sprint finds it in the index.

Rules:

- Enrich what the development proved, not what it supposed: an unverified rule is
  written as a question or left out.
- Short and factual, in the language of the existing page or diagram. A requirement
  that comes from a ticket names its key.
- A 409 answer means someone changed the page or the diagram meanwhile: read it again,
  apply the change to the new version, show it again.
- The user may refuse an enrichment, or all of them: the work is done without them.
