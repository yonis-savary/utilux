---
name: git-auto
description: Turns on autonomous Git mode for the rest of the session — the agent creates its branches, commits and pushes whenever it sees fit, without asking. Started only by the user with `/git-auto`; `/git-auto-stop` turns it off.
disable-model-invocation: true
---

From now on and **until `/git-auto-stop` or the end of the session**, the rule "Never commit or push unless I ask" from the **Git** section of `~/.claude/guidelines/guidelines.md` is lifted. The rest of that section still applies, in particular the commit message conventions (the project's own first).

# What is allowed without asking

- **Create a branch** as soon as the work needs one, named after the project's conventions (read `git branch -a` and the history to find them).
- **Commit as you go**: one commit per concern, as soon as a coherent step is done, without waiting for the end of the task.
- **Push** the working branch (`git push -u origin <branch>` the first time), whenever the agent sees fit.

# Protected branch (`main`, `master`, `develop`, release branches…)

- **Committing** to it is allowed, but warn the user at every commit, naming the branch.
- **Pushing** to it requires the user's explicit permission, asked for every time.

# What stays forbidden, whether the mode is on or not

- **Rewriting history that was already pushed** (`push --force`, rebase or amend of a pushed commit) without an explicit request from the user.
- Opening, merging or closing a pull request: this mode does not cover it.
- **Committing a secret** (`.env`, credentials, token, key…), even when asked. If the user has no other choice, they commit it by hand: the agent leaves the file out of its commits and tells them.

# When entering the mode

Confirm in one sentence that autonomous Git mode is on, remind the user that `/git-auto-stop` turns it off, then resume the current work. If there are already uncommitted changes that form a coherent step, commit them.
