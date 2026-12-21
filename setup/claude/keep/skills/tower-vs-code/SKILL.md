---
name: tower-vs-code
description: >-
  Blocking CHECK of the implementation of a ticket against its specification: a
  context-free subagent compares the diff of the ticket's branch with the need page
  (A) and the architecture diagram (B) of the Tower sprint, and returns the
  requirements not implemented, the behaviour the specification never asked for, and
  the divergences from the architecture; the QA pass and the pull request wait until
  each gap is settled or accepted by the user. Step IV of `tower-ticket`. Not a bug
  review (`branch-review`). Argument: a ticket key or a branch (`/tower-vs-code
  SCRUM-123`). Use when the user invokes `/tower-vs-code`, once the implementation of a
  ticket is committed, before the QA pass or the pull request, or on "le code colle au
  cahier des charges ?", "vérifie l'implémentation contre la spec".
---

# CHECK: the code against the specification

Step IV of `tower-ticket`. Follow the protocol of `~/.claude/skills/tower-ticket/check.md`,
with the inputs and the grid below.

This CHECK is about conformity to (C), not about bugs: a bug that (C) says nothing about
belongs to `branch-review`.

## Inputs

- **Reference**: (C), `requirements.md` and `architecture.json`.
- **Work checked**: the ticket's branch, committed. Uncommitted changes are not seen:
  say so and ask whether to commit first. The base is the pull request's destination
  when there is one, otherwise the branch the worktree was created from. Give the
  subagent the path of the worktree and the command `git diff origin/<base>...HEAD`.
- **Repository**: the same worktree, to follow the code around the diff.

## Grid

```markdown
1. Every rule and acceptance criterion of the need is implemented. For each, say where (`file:line`), or that it is absent.
2. Every behaviour the diff adds is asked for by the specification. A behaviour it never mentions (a new rule, a default, a refusal, a side effect) is a gap.
3. The code diverges from the architecture: an element of the diagram missing or built differently, a class, field, flow or state that the diagram does not have, a responsibility in another layer than the diagram says.
4. The cases the specification lists (errors, refusals, empty data, rights, limits, existing records) are each handled as it says.
5. The tests: each acceptance criterion is covered by a test of the diff, or say which are not.
```
