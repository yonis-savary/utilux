# The CHECK protocol

Shared by `tower-vs-requirements`, `tower-vs-archi`, `tower-vs-design` and `tower-vs-code`.
A CHECK challenges one piece of work against a written reference: it looks for
contradictions, gaps and ambiguities, not for style.

Whoever produced the work rereads it with the assumptions that produced it, and does not
see what they hide. So a CHECK is never done by the agent that did the work: it is done
by a **context-free subagent** that receives the reference and the work, and nothing
of the conversation.

## 1. Gather the inputs as files

Everything the subagent reads is written to `<scratchpad>/tower-ticket/<key>/`, with
absolute paths. It never reads Tower itself: what it checks is exactly what you give it.

- **The reference**, as the calling skill names it. When it includes (A) or (B), read
  them fresh from Tower even if you read them earlier:
  - (A) `get_doc_page` of the page titled `<key> — Requirements`, written to `requirements.md`;
  - (B) `get_diagram` of the diagram titled `<key> — Architecture`, written to
    `architecture.json` as returned (nodes, edges, descriptions).

  Both are found in the index of the sprint the conversation is attached to. One of them
  is missing when the CHECK needs it: say so, and run the step of `tower-ticket` that
  produces it first.
- **The work checked**, as the calling skill says: a draft, mock-ups, a diff.

## 2. Launch the subagent

- `Agent` tool, `subagent_type: general-purpose`. **Never `fork`**: a fork inherits the
  conversation, which defeats the purpose of the CHECK.
- The brief holds only the inputs, the grid of the calling skill, the constraints and
  the output format. Never your conclusions, your doubts, what you think is fragile, nor
  what the user said about the work.

Brief, to copy while replacing the `<…>`:

```markdown
You challenge a piece of work against its reference, cold. You have no context on this work, and that is intentional: judge from the files alone.

## Inputs

- Reference: <absolute paths of the reference files, one line each saying what it is>.
- Work checked: <absolute paths, one line each saying what it is>.
<- Repository: <absolute path>, read-only, when the grid needs the code.>

## What you look for

<the grid of the calling skill, as is>

Ignore wording, style and formatting, unless they make a requirement ambiguous.

## Constraints

- Read-only: change no file, run nothing on the local stack, touch no git state, call no tool that writes anywhere.
- An unverified point is not a gap. Quote the passage of the reference and the passage of the work it rests on.

## Output

In English, a numbered list, most serious first. Each gap gives:
- its kind: **contradiction** (the work says the opposite of the reference), **gap** (the reference requires something the work lacks, or the work relies on something the reference never says), **ambiguity** (the reference allows several readings and the work picks one silently);
- the passage of the reference, quoted, with where it is (section, node id);
- the passage of the work, quoted, with where it is (section, node id, `file:line`), or "absent";
- why it is a gap, in one or two sentences;
- the question that settles it, phrased for the user or the product team.

End with what you could not check, and why. Nothing found: say so in one line, without padding.
```

## 3. Sort what comes back

A subagent presents its mistakes with the same confidence as its findings. Read each
gap against the quoted passages:

- **Kept** when the passages say what the subagent says.
- **Dismissed** only when a passage of the reference or of the work contradicts it, or
  the quote does not exist. Quote the passage that dismisses it. A gap you merely
  disagree with is kept: that is the whole point of a cold reader.

## 4. Block until every kept gap is settled

The CHECK is **blocking**. While one kept gap is open, the next step of `tower-ticket`
does not start, unless the user says explicitly to go on despite it.

Present the kept gaps to the user, numbered, each with its question, then the dismissed
ones with the passage that dismisses them, then what the subagent could not check. For
each kept gap, propose one way to settle it:

- **fix the work**: the draft, the code, the diagram;
- **amend the reference**: a change to (A) or (B), shown before and after, written in
  Tower only on the user's yes (`edit_doc_page`, `update_diagram`);
- **ask the product team**: the question, ready to forward; the gap stays open until
  the answer comes, or until the user decides;
- **accept it**: only on the user's explicit word. Record it in the section
  `Accepted gaps` of (A): the CHECK, the gap in one sentence, the user's reason, the
  date.

Once the work or the reference changed, run the CHECK again, with a new subagent and
the new files. Its new gaps are handled the same way. The CHECK passes when a run
returns no kept gap, or every remaining one is accepted.

## 5. Report

One line to the user: the CHECK passed, how many gaps were fixed, amended, accepted.
