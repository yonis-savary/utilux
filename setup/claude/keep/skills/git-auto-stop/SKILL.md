---
name: git-auto-stop
description: Turns off the autonomous Git mode opened by `/git-auto` and restores the Git rules of the personal guidelines — no more commits or pushes without being asked. Started only by the user with `/git-auto-stop`.
disable-model-invocation: true
---

From now on, the permission granted by `/git-auto` is **withdrawn**. The **Git** section of `~/.claude/guidelines/guidelines.md` applies again as written: commit and push only when the user explicitly asks.

# When leaving the mode

1. Do not commit or push anything more, including work in progress.
2. Give a status in a few lines:
   - the current branch;
   - the commits created during the mode and whether they are pushed (`git log --oneline @{u}..` if an upstream exists, otherwise the commits missing from every remote branch);
   - the uncommitted changes (`git status --short`).
3. Confirm in one sentence that the guideline rules are restored. Do not offer to push anything: it is up to the user to ask.
