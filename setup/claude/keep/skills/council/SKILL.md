---
name: council
description: >-
  Council of three subagents for a structuring decision (new feature, architecture
  change, technology choice), inspired by yogirk/agent-council. The Researcher looks
  for whether the decision was already made elsewhere in the project and the Standard
  establishes industry practice, in parallel; the Pessimist then attacks every
  solution they found. Result: a top 3 of solutions, from the safest to the least
  safe, each in 2-3 sentences with its strongest argument. Read-only: nothing is
  modified. Argument: the decision to make
  (`/council faut-il passer les exports en jobs asynchrones ?`). Not for a hotfix.
disable-model-invocation: true
---

This skill **modifies nothing**: no file, no git, no data. It produces a recommendation; the decision belongs to the user.

# 0. Frame the question

- The question is the skill's argument, otherwise the current topic of the conversation.
- **Hotfix, one-off fix or factual question**: say in one sentence that the council is not meant for that, and stop.
- If the decision is too vague to be attacked (no context, no constraint), ask the user **one** question before launching anything.
- Write a shared **brief**, reused as is by the three agents: the decision to make, the repository and the stack, the known constraints, the user's proposal if they have one. The subagents do not see the conversation: the brief is all they know.

# 1. Researcher and Standard, in parallel

Both agents start **in the same message** (`Agent` tool, never `fork`: they must judge without the conversation's leanings). Each prompt starts with the brief and reminds them: read-only, modify nothing, return at most 3 solutions.

**Researcher** — `subagent_type: Explore`, "very thorough" search.
> Search this repository for whether this decision, or a similar one, has already been made: an existing pattern, a module that solves a close problem, a doc, an ADR, a commit (`git log --grep`, `git log -S`). For each precedent: where it is (`file:line`), what it does, whether it is recent or legacy. Distinguish what the project does today from what it has abandoned. If nothing exists, say so. Return at most 3 solutions drawn from these precedents.

**Standard** — `subagent_type: general-purpose`.
> Establish the industry standard for this decision in this stack: what the official documentation of the framework and of the tools already in place recommends, then recognized practices. Read the repository's dependency files to know the actual versions. Cite your sources (URL or doc). Prefer what the project and its framework already offer over a new dependency. Return at most 3 solutions, each with its sources.

# 2. List of candidates

Merge the solutions from both reports into a list of **3 to 5 candidates**, with no duplicates: two identical solutions coming from both agents count as one, and that overlap is an argument. Add the user's proposal if it is not there. Each candidate: a short name, its description in 2 sentences, its origin (precedent in the project, standard, both).

# 3. Pessimist

A single agent, `subagent_type: general-purpose`, which receives the brief and **all** the candidates, so it can compare them.
> For each solution, look for every reason it would fail in this project: incompatibility with the existing code (check it in the repository), framework limits, edge cases, performance, security, migration and maintenance cost, what breaks in six months. Classify each objection: **blocking** (the solution cannot work here), **serious** (it works, at a real cost) or **minor**. Do not propose a new solution. An unverified objection is flagged as an assumption.

# 4. Synthesis

Rank the candidates by **guarantee of working**: an unlifted blocking objection rules the candidate out; then, fewer serious objections, then a precedent in the project, then overlap with the standard. An objection from the Pessimist that the Researcher's report contradicts (the code proves it already works) is lifted.

Present, in the user's language:

```
## Council: <the decision, in one line>

### 1. <name>
<2-3 sentences: what it is and why it comes first.>
**Strongest argument:** <one sentence, with its source: file:line, doc or URL>
**Main risk:** <the Pessimist's heaviest objection, in one sentence>

### 2. <name>
…

### 3. <name>
…

**Ruled out:** <candidate> — <the blocking objection, in one sentence>
**Recommendation:** <number 1, or why the gap between 1 and 2 is too thin to decide without the user>
```

- Fewer than 3 surviving candidates: present those that remain and say so.
- The three agents contradict each other and neither the code nor a source settles it: say so in the recommendation; it is a decision for the user to make.
- Stop there and wait for their choice: implement nothing.
