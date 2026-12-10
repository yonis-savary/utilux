# Working on tickets in parallel

Several Claude sessions can work on different tickets of the same repository at once, while the machine runs a
single local stack. Each session writes code in its own worktree; the **main clone** is what the stack runs, and
sessions borrow it one at a time through a lock, with `gxlock`.

This applies to any repository whose local stack runs from the main clone (mounted or synced into containers).
While ticket sessions run, nobody edits the main clone by hand: it belongs to the sessions borrowing it.

## Which mode

- **Single session, by default.** Work directly in the main clone: no worktree, no lock. Before the first write or
  stack command, run `gxlock status`; if a ticket session holds the lock, leave the main clone alone and tell the user.
- **Worktree, for ticket work.** As soon as the task is a ticket (a Jira key, a Tower task, a skill that takes a
  ticket), everything below applies.

## Worktree

- One worktree per ticket, **outside the main clone**: `<main-clone>.worktrees/<ticket>`, e.g.
  `git worktree add ../<repo>.worktrees/<ticket> -b <branch> origin/<base>`, then `EnterWorktree` with `path`.
- Never under `.claude/worktrees/` or anywhere inside the main clone: a stack that mounts or syncs the main clone
  would pick up every file a session writes, under the feet of whoever is testing.
- Read, write and commit in the worktree only. Never edit a file of the main clone.
- A worktree you no longer need can be removed without asking, once everything in it is committed and it does not
  hold the lock: leave it (`ExitWorktree` with `keep`), then `git worktree remove <path>`, which refuses on
  uncommitted changes. Never `--force` it. The branch stays, so nothing is lost.

## What needs the lock

Everything that runs against the stack: the test suite, browser tests, asset builds, framework and package-manager
commands run in the containers, and any write to the local database. Reading code, writing it, `git` and file
searches do not.

## Borrowing the main clone

1. **Commit** in the worktree (a WIP commit is fine, squash it later): the main clone only receives commits.
2. **`gxlock acquire`**. If the stack is busy, wait in the background (`Monitor`, `until gxlock acquire; do sleep 30;
   done`) and keep working on what does not need it meanwhile.
3. **`gxlock switch`**: the main clone checks out your HEAD, detached. If the stack syncs files asynchronously,
   check that a file your commit changed is up to date in the container before running anything. If your branch
   changes a dependency lockfile, reinstall the dependencies in the stack.
4. **Run** what you need. A fix is made in the worktree, committed, then `gxlock switch` again.
5. **Bring generated files back.** A command run in the stack (a build, a code generator) writes its output into
   the main clone: `gxlock bring` moves every uncommitted change of the main clone into your worktree and cleans
   the main clone. Review and commit them there.
6. **Revert your data changes when you can.** Writing to the local development database needs no confirmation
   from the user. Before releasing, delete the rows you added and restore the values you changed when that is
   simple (note them before changing them); leaving them is acceptable.
7. **`gxlock release`**. It refuses while the main clone holds uncommitted changes.

Hold the lock only while running something. Release it before asking the user a question, before a long
exploration or rewrite, and when your turn ends: another session may be waiting.

## Orphan locks

Each `gxlock` command refreshes the lock. A lock unused for more than **2 hours** is an orphan: `gxlock status`
says so, and `gxlock release --force` frees it. Force it **only when the user asks**, never on your own. If it
reports changes left in the main clone, show them to the user rather than discarding them.
