---
name: tower-vs-design
description: >-
  Blocking CHECK of the mock-ups of a ticket against its specification: a
  context-free subagent compares the mock-ups (Jira attachments, exports, screenshots)
  with the need page (A) and the architecture diagram (B) of the Tower sprint, and
  returns the screens or states the specification requires but the mock-ups lack,
  what the mock-ups show that the specification never says, and the contradictions;
  the next step waits until each gap is settled or accepted by the user. Step III of
  `tower-ticket`. Argument: a ticket key (`/tower-vs-design SCRUM-123`). Use when the
  user invokes `/tower-vs-design`, when mock-ups of a ticket are at hand before its
  implementation, or on "challenge les maquettes", "les maquettes collent au besoin ?".
---

# CHECK: the mock-ups against the specification

Step III of `tower-ticket`. Follow the protocol of `~/.claude/skills/tower-ticket/check.md`,
with the inputs and the grid below.

## Inputs

- **Reference**: (C), `requirements.md` and `architecture.json`.
- **Work checked**: every mock-up, in `<scratchpad>/tower-ticket/<key>/mockups/`, one
  image file each, named after the screen it shows. Describe in one line what each one
  is and where it comes from (attachment, export, screenshot). Without any mock-up,
  there is nothing to check: say so and stop.

## Grid

```markdown
1. Every screen, state and message the specification implies is drawn: the nominal state, empty data, loading, each error and refusal, each role that sees the screen differently. Name the ones missing.
2. Every element of the mock-ups (field, button, column, option, message, rule written on screen) is required by the specification. An element it never mentions is a gap: either the specification lacks a rule, or the mock-up goes beyond the ticket.
3. A mock-up contradicts the specification: a field the architecture does not store, a choice the rules forbid, a wording that states another rule, a flow that skips a step of the architecture.
4. The constraints of the inputs: required or not, formats, limits, defaults. The mock-up and the specification must agree, or one of them must say it.
5. The journey: from which screen the user arrives, where each action leads, what happens after saving or cancelling. A transition the mock-ups leave undecided is a gap.
```

The mock-ups usually settle their gaps by amending (C) rather than the images: propose
the change to (A) or (B) the gap calls for.
