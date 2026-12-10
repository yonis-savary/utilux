---
name: clean-comments
description: Cleans up the comments added on the current branch by applying the "Comments" rule of the personal guidelines, directly in the working tree, without committing anything
---

This skill **modifies files but never commits or pushes**. It only touches comments introduced by the branch: those that already existed on the base are out of scope.

**STOP EVERYTHING IF ANY OF THE COMMANDS FAILS**: the rest of the skill depends on it.

# The rule

The only reference is the **Comments** section of `~/.claude/guidelines/guidelines.md` (already loaded through `CLAUDE.md`; otherwise read it). Do not rephrase or soften it here: every decision in step 4 refers to it.

# Steps

## 1. Base branch

```bash
gxb
git status --porcelain
```

Determine the base exactly as step 2 of the `mr-resume` skill does, without reimplementing a different logic. If the user gave a base in the conversation, theirs wins. Announce the chosen base and continue.

## 2. Scope

```bash
MB=$(git merge-base origin/<base> HEAD)
git diff --name-only $MB
git diff -U0 $MB -- <file>
```

The diff goes from the merge-base **to the working tree**: it covers the branch's commits and the uncommitted changes. Ignore generated files, vendored files, lockfiles and translations.

## 3. Find the added comments

In the `+` lines, note every comment according to the syntax of the file's language: docblocks, line comments, block comments, comments in templates.

Open the file **in its current state** to see each comment next to the code it accompanies: a comment is judged beside its code, never on its own.

A comment that already existed on the base and was only moved or reindented is not added: leave it.

## 4. Decide, comment by comment

For each one, a single decision:

- **Delete** — it is neither a technical implementation constraint nor a binding business rule. This is the default case, and the case of every docblock that describes a class, a method, a property or a constant.
- **Reduce** — a docblock that mixes a description with a type annotation useful to static analysis: keep only the type tag. A tag that repeats the signature's native type is deleted too.
- **Shorten** — the comment is justified but runs longer than one short sentence: cut it down to the core of the constraint.
- **Keep** — a technical constraint or a business rule, already in one short sentence. `TODO` / `FIXME` / `HACK` with context are kept.

When in doubt, delete: that is what the rule says.

If a deleted comment made up for an unclear name or structure, **do not refactor**: flag it in the report, the user will decide.

## 5. Apply

Make the deletions and rewrites. Touch only comments: no other line of code changes.

Leave the file clean: no empty docblock, no orphan blank line left by a deletion, indentation intact.

**Do not commit anything, do not push anything.**

## 6. Report

Show:

- the chosen base and the number of files examined,
- the number of comments deleted, reduced, shortened and kept,
- for each comment **kept or shortened**: `file:line` and the constraint it carries, in a few words,
- the places where a deleted comment was hiding a naming or structure problem,
- the output of `git diff --stat`.

Do not list the deleted comments one by one: the diff shows them.
