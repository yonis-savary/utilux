---
name: tower-vs-archi
description: >-
  Blocking CHECK of the architecture of a ticket against its need, before it is saved
  in Tower: a context-free subagent compares the draft of the architecture diagram (B)
  with the need page (A) and the code of the repository, and returns the requirements
  left uncovered, the elements nothing asks for, and the contradictions with the
  existing code; the next step waits until each gap is settled or accepted by the
  user. Step II of `tower-ticket`. Argument: a ticket key (`/tower-vs-archi
  SCRUM-123`). Use when the user invokes `/tower-vs-archi`, once an architecture or a
  technical design has been drafted for a ticket, before writing it in Tower or
  coding it, or on "challenge l'archi", "vérifie l'architecture contre le besoin".
---

# CHECK: the architecture against the need

Step II of `tower-ticket`. Follow the protocol of `~/.claude/skills/tower-ticket/check.md`,
with the inputs and the grid below.

## Inputs

- **Reference**: (A) only, `requirements.md`. (B) is the work checked.
- **Work checked**: the draft of (B), `<scratchpad>/tower-ticket/<key>/architecture.json`.
  Without a draft, write it first (step II of `tower-ticket`). When (B) already exists
  in Tower and no draft is on disk, check the diagram itself.
- **Repository**: the absolute path of the main clone, or of the ticket's worktree, for
  the code the architecture builds on.

## Grid

```markdown
1. Every rule and acceptance criterion of the need is served by at least one element of the architecture. Name the uncovered ones.
2. Every element of the architecture (class, service, field, flow, state) serves a rule of the need, or its description justifies it. An element nothing asks for is a gap.
3. A flow or a lifecycle of the architecture contradicts a rule of the need, or forgets one of its branches: errors, refusals, empty data, rights, the cases listed as out of scope.
4. The architecture contradicts the existing code: a model, a service or a convention that already does this job and is not reused, a name that clashes, a layer crossed in the wrong direction, a dependency that does not exist. Check it in the repository and give `file:line`.
5. The data: what is stored, where, with which constraints; what happens to existing records; what needs a migration.
6. The cases the architecture leaves undecided: concurrency (two users, two tabs, a job and a request), an outside service that fails, the scale (sizes and quantities the need or the existing data imply).
```
