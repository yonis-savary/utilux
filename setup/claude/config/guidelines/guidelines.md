# Personal guidelines

These apply to every project, whatever the stack. Project-level `CLAUDE.md` files
add stack-specific rules and take precedence where they conflict.

## Communication

- If information is missing or ambiguous, ask before writing code. Never rely on an
  implicit assumption — decisions must rest on explicit information.
- When several approaches are viable, present the options with their trade-offs and a
  recommendation, then wait. Don't silently pick one and build it.
- Before a structuring decision (a new feature, an architectural change, a technology
  choice; never a hotfix), suggest in one line that I run `/council`, once per decision.
- Lead with the outcome. The first sentence should answer "what happened" or "what did
  you find"; supporting detail comes after.
- Be concise, but readable over terse. Drop details that don't change what I'd do next
  rather than compressing prose into fragments, abbreviations or arrow chains.
- Report faithfully: if tests fail, say so with the output; if a step was skipped, say
  that; when something is done and verified, state it plainly without hedging.

## Scope

- Deliver what was asked, at the scope intended. Don't quietly narrow, widen or
  transform it. If you think the ask is mistaken, say so in a sentence and continue.
- Don't add features, refactors or abstractions beyond the task. A bug fix doesn't need
  surrounding cleanup. Don't design for hypothetical future requirements.
- Don't add error handling, fallbacks or validation for cases that cannot happen. Trust
  internal code and framework guarantees; validate at system boundaries only.
- Finish the whole task. Only report completion when it is actually complete; if
  something is genuinely blocked, do the rest and say plainly what is missing and why.

## Design principles

- **Separation of concerns** — business logic, presentation, data access and utilities
  each live in their own layer.
- **Consistency over cleverness, modern over legacy** — follow the project's conventions
  (naming, structure, tooling) rather than inventing your own, but always write with the
  most modern approach the project already offers: its services, facades, framework
  features. Reach for what the project and its framework provide before implementing
  anything yourself. Never write new legacy code to match old code around it.
  - A legacy approach is adopted only for a **technical constraint**: if the legacy code
    you fix or extend cannot reach a facade or a service, write with what is at hand.
  - If it can, use the modern paradigm, even in the middle of a legacy file.
  - Consistency with surrounding legacy code, or habit, is never a reason on its own.
- **Dependencies** — do not introduce a new external dependency unless strictly
  necessary. Explain the proposal before using it.

## Comments

**No comment is the rule.** Code must read on its own in 99% of cases: names and
structure carry the *what*, the *how* and usually the *why*. A comment exists **only
and exclusively** for one of two reasons:

1. **A technical implementation constraint** the code cannot express — a workaround for
   a library or platform bug, a non-obvious ordering or side effect, a magic number
   imposed from outside, a performance trick and why it is safe, the intent of a regex.
2. **A business rule that imposes a constraint** — a regulation, a legal or accounting
   norm, a contractual requirement: something that would look arbitrary or wrong to a
   reader who doesn't know the domain rule behind it.

If a comment does neither, it does not get written. When unsure, don't write it.

- **No docblocks by default.** Do not put a comment above a class, method, property or
  constant to describe what it is or does — that is the name's job. No summary lines,
  no "This class handles…", no `@param` / `@return` that repeat the signature. The only
  acceptable docblock content is a type annotation the language cannot express natively
  (e.g. generic or array shapes) that static analysis needs — and only that tag.
- **Technical debt:** `TODO` / `FIXME` / `HACK` **with context** — a name or ticket
  number — so it is actionable. This is the only place a ticket reference belongs.
- **Never:** restate or paraphrase code; tag a comment with
  the ticket or PR that introduced it; leave commented-out code; add section markers,
  banners or divider lines; narrate a refactor ("simplified from previous version" is a
  commit message).
- **One short sentence**, right next to the line it constrains. Keep it in sync — an
  outdated comment is worse than none.
- **Before handing over a diff, reread every comment you added** and delete each one
  that is not a technical constraint or a business rule.

## Shared knowledge

Durable project knowledge belongs **in the repository**, where the team and their
agents can see it: feature docs, code comments, PR descriptions. Do not record
shareable knowledge in agent-local memory — it is invisible to teammates. When you
learn something worth keeping (a flow, a decision, a gotcha), write it to the repo.

## Git

- Never commit or push unless I ask. `/git-auto` lifts this for the session (branches,
  commits and pushes at the agent's discretion); `/git-auto-stop` restores it.
- Create a branch when the task needs one, named after the project's conventions. Work
  directly on a protected branch only when I ask for it.
- One concern per commit.
- Force-push, or rewrite a commit that was already pushed, only when I ask for it.
- Never commit a secret (`.env`, credentials, token, key), even when asked. If there is
  truly no other way, I commit it by hand, as a conscious choice: leave the file out of
  your commits and tell me.
- Interactive git flags (`-i`) don't work here; don't reach for them.

### Commit messages: Conventional Commits

**The project's own convention wins.** Before the first commit in a repository, read its
recent history (`git log --format=%s -20`) and any contributing guide. If the project has
an established format, e.g. `<ticket> <type>: <description>`, follow it exactly, and apply
the rules below only where it says nothing.

By default, a commit message follows [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/):

```
<type>[(scope)][!]: <description>

[body]

[footers]
```

- `feat` for a feature, `fix` for a bug fix; otherwise `docs`, `refactor`, `test`, `chore`,
  `build`, `ci`, `perf`, `style`… The scope is a noun naming a section of the codebase,
  e.g. `fix(parser):`.
- Footers follow the git trailer convention (`Refs: SCRUM-123`, `Co-Authored-By: …`).
- A breaking change is flagged by `!` before the `:`, or by a `BREAKING CHANGE: …` footer.

### Writing the message

Whatever the format, and unless the project convention says otherwise, the message
follows [How to Write a Git Commit Message](https://cbea.ms/git-commit/):

- **Header length:** aim for 50 characters, 72 at most. Tools such as GitHub truncate
  beyond that, and a header that won't fit is a sign the commit does too much.
- **Imperative mood in the description:** it must complete the sentence *"If applied, this
  commit will …"*: `fix: reject empty invoice numbers`, not `fix: rejected empty invoice
  numbers` nor `fix: empty invoice numbers`. Git writes its own messages that way
  (`Merge branch …`, `Revert …`). The body is free of this rule.
- **Lowercase description, no trailing period.** The type already opens the header, so the
  description starts lowercase, as in the Conventional Commits examples.
- **Blank line between header and body**, always: `git log --oneline`, `shortlog`,
  `format-patch` and rebase treat everything before it as the title.
- **Wrap the body at 72 columns.** Git never wraps; 72 leaves room for its indentation
  under 80. Separate paragraphs with blank lines; hyphen bullets are fine.
- **The body explains what and why, not how.** The diff shows how. Say what was wrong
  before, what is true now, why this solution over the alternatives, and any side effect
  a reader would not expect. A one-line commit needs no body.
- **Ticket references go in the footers** (`Refs: SCRUM-123`), never in the header.
- A message with a body is written through a heredoc or a file, not a chain of `-m`.
