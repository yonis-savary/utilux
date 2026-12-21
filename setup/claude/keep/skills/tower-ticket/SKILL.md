---
name: tower-ticket
description: >-
  Hub of the development of a ticket with Tower, from the need to the pull request,
  in five steps that each end on a blocking CHECK by a context-free subagent: I. the
  need, read from the ticket and saved as a Tower documentation page (A); II. the
  architecture, saved as a Tower diagram (B), (A) + (B) forming the specification
  (C); III. the mock-ups, checked against (C); IV. the implementation, checked
  against (C); V. the Playwright QA pass against (C), then the pull request. Says at
  each step which skill to run (`tower-sprint`, `tower-vs-requirements`, `tower-vs-archi`,
  `tower-vs-design`, `tower-vs-code`, `tower-qa-chart`), and picks up where a
  previous session stopped. Argument: a ticket key (`/tower-ticket SCRUM-123`). Use
  when the user invokes `/tower-ticket`, or starts the development of a ticket:
  "développe SCRUM-123", "on attaque le ticket SCRUM-123", "prends ce ticket de bout
  en bout", "lance le process Tower sur ce ticket". Not for a one-line fix.
---

# Developing a ticket with Tower

A development goes wrong mostly where nobody wrote down what was decided: a need
understood one way, an architecture that forgets a rule, a screen that shows a case the
code ignores. Here every step leaves a written trace in Tower, and every step is
challenged against what the steps before it wrote, by a reader who did not take part.

The process lives in the Tower sprint the conversation is attached to:

- **(A)**: the documentation page `<key> — Requirements`, the need, linked to the sprint;
- **(B)**: the diagram `<key> — Architecture`, linked to the sprint;
- **(C)** = (A) + (B): the full specification. Every later step is checked against it.

Every CHECK follows the protocol of `~/.claude/skills/tower-ticket/check.md`: a
context-free subagent, then gaps that **block the next step** until each one is fixed,
amended in (C), or accepted by the user in so many words. Never start a step while the
CHECK of the previous one has an open gap.

Every Tower tool whose description starts with [write] changes shared data: show what
it will write and get the user's yes before calling it. Talk to the user in their
language; (A) and (B) are written in English.

## 0. Attach and find where things stand

1. **The ticket**: the key in the argument; without one, ask. `get_jira_issue` to check
   it exists.
2. **The sprint**: every step needs the conversation attached to a Tower sprint. If it
   is not yet, run the `tower-sprint` skill: with the sprint the user named, otherwise
   the sprint of the task whose `jira_key` is the ticket's key (`list_tasks`), otherwise
   the active sprint. No task of the sprint carries the key: propose
   `create_task_from_jira_issue` and its placement in the sprint, as a write.
3. **Where things stand**, from the sprint's index:

   | Found | Resume at |
   | --- | --- |
   | Neither (A) nor (B) | I |
   | (A) only | II |
   | (A) and (B), no branch for the key | III |
   | A branch for the key (`git branch -a --list '*<key>*'`), no pull request | IV, starting with `tower-vs-code` on what exists |
   | A pull request (`search_repository_pull_requests`) | V |

   Say in two lines where the ticket stands and which step starts. The user may choose
   another one. Steps before it are not replayed.

## I. The need → (A)

1. **Read the need**: the ticket's description and comments (`get_jira_issue`), its
   attachments when they hold specifications (`get_jira_attachment`), and the sprint's
   pages whose title bears on the ticket (lazily, as `tower-sprint` says).
2. **Draft (A)** in `<scratchpad>/tower-ticket/<key>/requirements.md`:

   ```markdown
   # <key> — Requirements

   ## Context
   Why this ticket exists, for whom, in a few sentences.

   ## Rules
   - Each business rule, one per line, followed by its source in parentheses
     (`(<key>, description)`, `(<key>, commentaire de <name>)`, `(page « … »)`).

   ## Acceptance criteria
   - Each observable result that says the ticket is done.

   ## Out of scope
   - What the ticket explicitly does not cover.

   ## Open questions
   - What the sources leave undecided, for the product team.

   ## Accepted gaps
   ```

   Write only what the sources say. An inference is a question, not a rule.
3. **CHECK**: run the `tower-vs-requirements` skill.
4. **Save (A)**: show the final page, then `create_doc_page` titled `<key> — Requirements` and
   `add_sprint_doc_page`. When (A) already exists, `edit_doc_page` instead.

## II. The architecture → (B)

1. **Design** from (A) and the code: read the repository's `CLAUDE.md` and the code the
   ticket touches, follow its conventions. When several designs are viable, present
   them with their trade-offs and a recommendation, and let the user choose (suggesting
   `/council` once).
2. **Draft (B)** in `<scratchpad>/tower-ticket/<key>/architecture.json`, in the format
   given by `get_diagram_format`. One document may mix its sections:
   - **classes** (`class`, `interface`, `enum`, and their relation edges) for the model
     and the services added or changed;
   - **flowchart** (`step`, `decision`, `result`) for the main flows: request, job,
     user journey;
   - **states** (`state`, `initial`, `final`) for a lifecycle.

   Each node's description says which files it lives in and which rules of (A) it
   serves (`Rules §3`). An element no rule asks for is either justified in its
   description or dropped. No `layout`: the editor places the nodes.
3. **CHECK**: run the `tower-vs-archi` skill.
4. **Save (B)**: describe the nodes and edges rather than dumping the JSON, then
   `create_diagram` titled `<key> — Architecture` and `add_sprint_diagram`. When (B)
   already exists, `update_diagram` instead.

(C) is now complete.

## III. The mock-ups

1. **Find them**: the ticket's image attachments (`get_jira_attachment`), the sprint's
   links (a design tool's link that cannot be read: ask the user for exports or
   screenshots), images the user gives.
2. **None**: say so in one line and go on to IV. The step is skipped, not passed: say
   it again in the pull request.
3. **CHECK**: run the `tower-vs-design` skill.

## IV. The implementation

1. **Work in a worktree** for the ticket, as the personal guidelines on parallel
   tickets say, on a branch named after the project's rules.
2. **Implement (C)**, following the repository's `CLAUDE.md`, with its tests. A
   decision taken during the implementation that (C) does not cover is written into
   (C) before going on (shown, confirmed), not left in the code alone.
3. **CHECK**: commit the work, then run the `tower-vs-code` skill on the branch's diff.

## V. The QA pass and the pull request

1. **QA**: run the `tower-qa-chart` skill on the ticket. (C) is the first source of its
   expected results.
2. **A diverging branch** of the QA chart goes back to IV: fix, then `tower-vs-code`
   on the fix, then replay the QA pass.
3. **The pull request**, once the QA pass holds no divergence the user has not
   accepted: push the branch, then `create_pull_request` through Tower, as a draft
   unless the user says otherwise. Its description follows the repository's
   conventions and says what (C) asks, what was built, the accepted gaps of (A), a
   skipped step III, and the titles of (A), (B) and the QA diagram.

## End of each step

One line to the user: the step done, its CHECK result, what was written in Tower, and
the next step. Go on to the next step unless the user stops you or a CHECK has an open
gap. Before the user's yes on a write, nothing is written.
