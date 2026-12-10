---
name: branch-review
description: >-
  Self-review of your own branch before sending it for review: cold review by a
  context-free subagent (effort xhigh) in a worktree, reproduction of each finding
  on the main clone borrowed through a lock (`gxlock`), in the browser with
  Playwright or through a test, then presentation of the reproduced findings. The
  user picks which ones to fix; the fixes are made in the branch's worktree,
  committed, then verified in turn under the lock. Argument: a branch or a ticket
  key (`/branch-review SCRUM-123`), otherwise the current branch. Use when the user
  invokes `/branch-review`, asks "relis ma branche avant review", "self-review",
  "revue à froid de ma branche", "un second regard avant d'envoyer en review",
  "revue sans contexte puis corrige". Not for a colleague's PR (`branch-feedback`)
  nor for handling feedback already posted on a PR (`branch-fix`).
---

# Self-review of a branch

Whoever built the branch rereads it with their own assumptions, and so cannot see
what those assumptions hide. Here, a context-free subagent reads it like an outside
reviewer, each finding is proven on the local stack, and only the points the user
keeps get fixed.

An xhigh review is expensive: announce the target before launching it.

## 1. Pin down the target

- **Repository**: its slug is the name of the `origin` remote without the workspace
  or `.git` (`evoliz` for `triiptic/evoliz`). The main clone is the first entry of
  `git worktree list`.
- **Branch**: the argument.
  - A ticket key (`SCRUM-123`): `git fetch origin`, then
    `git branch -a --list '*<key>*'`. One branch: take it. Several: ask which one.
    None: say so and stop.
  - No argument: the current branch. If it is `master`, `develop` or a protected
    branch, stop.
- **PR and base**: `search_repository_pull_requests` (`repository`, `branch`). The
  base is the PR's destination branch. Without a PR, pick among `origin/master`,
  `origin/develop` and the `origin/feature/*` branches the one that gives the fewest
  commits of difference:
  `git rev-list --count $(git merge-base origin/<candidate> <branch>)..<branch>`.
- **Uncommitted changes** in the worktree holding the branch: the review covers
  commits only. Say so, and ask whether to commit first.

Announce the branch, the base and the number of commits.

## 2. Open the review worktree

A detached worktree, next to the main clone, never inside it:

```bash
git worktree add --detach <main-clone>.worktrees/<slug>-review <branch>
```

`<slug>` is the ticket key, otherwise the branch name with `/` replaced by `-`. If
it already exists, put it back on the branch (`git -C <path> checkout --detach
<branch>`) after checking that it is clean.

It is used for the review and the reproduction: temporary tests are committed there
freely, since it is detached and thrown away at the end. The branch itself is only
touched in step 6.

## 3. Launch the cold review

- `Agent` tool, `subagent_type: general-purpose`. **Never `fork`**: a fork inherits
  the conversation, which defeats the purpose of the review.
- `effort: xhigh`, never `max` (more than 25 minutes). `high` if the user asks for a
  lighter review. Invoking this skill counts as an explicit request for the effort
  level.
- **The brief contains only the target, the focus areas, the constraints and the
  output format.** Not the session's conclusions, the assumptions, the ticket, or
  what you suspect is fragile.

Brief, to copy while replacing the `<…>`:

```markdown
You are doing a cold code review. You have no context on this work, and that is intentional: form your judgment from the code alone.

## Target

- Repository: <absolute path of the review worktree> (<the stack in one line, for example for evoliz: legacy PHP under `public/` and Laravel 12, coexisting in the same repository>).
- The diff to review is `git diff origin/<base>...HEAD` (three dots). `git log origin/<base>..HEAD` gives the commit messages.
- Read each touched file in full when the diff is not enough. Also follow callers and callees outside the diff whenever a behaviour depends on them.

## What you are looking for

1. **Bugs**: wrong behaviour, edge cases, data written or dated incorrectly, race conditions between tabs, requests or pods, regressions on existing behaviour, leaks between companies or users, security issues.
2. **Performance**: cost added to every request (SQL, cache, serialization), unindexed or N+1 queries, commands or scheduled tasks that do not hold up at production scale. Say what scale you assume.
3. **Rabbit holes, blocking or inconsistent application states**: a user wrongly blocked or logged out, a redirect loop, data that never updates or updates twice, a divergence between two sources of truth (database, cache, sessions), different behaviour between two contexts of the application. Also cover outages of a dependency, progressive deployments, and code that works in tests but not in production.

Ignore style, naming and formatting, unless they hide a bug.

## Constraints

- Read-only: do not edit any file, do not change commits, do not stash, commit or push.
- Do not run anything on the local stack (tests, builds, commands in the containers): it is shared and reserved through a lock. You may read the code, use git and grep, and read the local dev database read-only.
- Do not use any tool that touches production.
- An unverified point is not a finding. Say what you read to establish it, and state your confidence level.

## Output

In French, as a list ranked from most to least severe. Each point gives:
- `file:line`;
- the category (bug, performance, blocking state, inconsistency);
- the severity (blocking, major, minor);
- the concrete scenario: which state or input produces which wrong result;
- how you established it and your confidence (high, medium, low);
- how to reproduce it on the local dev environment: the command, the test or the sequence of inputs that makes the wrong result appear, and what should then be observed. If you do not see how to reproduce it locally, say so and why;
- observable in the browser: yes or no. If yes, the user-side steps (pages opened, actions, tabs or devices) and what should be seen on screen if the problem exists;
- the fix direction, in one or two lines.

End with the areas you could not verify, and why. Do not summarize what the branch does.
```

While the review runs in the background: do not redo the review yourself, do not
read the subagent's output file, and never announce its results before the
notification.

## 4. Prove each finding

A subagent presents its mistakes with the same confidence as its real findings. No
finding is presented as feedback until it has been reproduced.

### Read

Take each finding at `file:line` and follow the scenario up to the announced result.
If reading contradicts it, it is **dismissed** without going further.

### Prepare the reproductions

In the review worktree, write the temporary tests that should fail on the described
scenarios, and commit them (throwaway commit). For each planned data mutation
(deleted cache key, modified row), note the value to restore.

### Reproduce under the lock, in a single pass

From the review worktree:

1. `gxlock acquire`. Stack busy: wait in the background with `Monitor`
   (`until gxlock acquire; do sleep 30; done`). An orphan lock is only forced if
   the user asks.
2. `gxlock switch`. If the stack syncs files asynchronously, check that a file
   changed by the branch is up to date in the container. If the branch changes a
   locked dependency file, reinstall. If it touches front-end sources, build
   according to the repository's rules, then `gxlock bring` and discard those
   generated files in the review worktree.
3. Replay all remaining findings, from the most direct to the heaviest:
   - tests and commands, as the repository's `CLAUDE.md` says;
   - the browser for observable findings (see below);
   - a temporary mutation of the dev data that forces the described state.

   Rereading the code does not count as a reproduction.
4. Restore the modified data, check that the main clone is clean, then
   `gxlock release`. The lock is never held during a question to the user.

### Browser

- If the repository provides the `playwright-qa` skill, follow it for accounts and
  credentials. If it provides `dev-test-account` and a blank account is needed, use
  it rather than modifying an existing account. Otherwise, drive the Playwright MCP
  tools directly.
- **Local environment only.** Never preprod or production, no real payment, no
  email to a real address.
- Several tabs: `browser_tabs` in a single Playwright server. Two devices: one
  journey in `playwright-chromium`, the other in `playwright-firefox`, which share
  neither cookies nor session.
- Time-related scenario: never wait for a real delay. Simulate the state in the dev
  data, say so, and restore it.
- Proof for each replayed finding: final URL, relevant visible text, screenshot
  stored in the scratchpad, data state reread read-only. Prefer a screenshot or
  `browser_find` to `browser_snapshot` on a heavy page.
- Close the browsers at the end of the pass.

### Verdicts

| Verdict | Meaning |
|---|---|
| **confirmed, browser** | reproduced on screen, with proof |
| **confirmed, test** | reproduced by a test, a command or a mutation, with what was run and observed |
| **not reproduced** | attempted without effect, or out of reach locally (production scale, race between pods). Say what was attempted and what would settle it |
| **dismissed** | wrong on reading the code, with the reason in one line |

## 5. Present and let the user choose

- The confirmed findings, from most to least severe, numbered, through
  `ReportFindings` when the tool is available (verdict `CONFIRMED`; severity
  `important` for a blocking or major issue introduced by the branch,
  `pre_existing` for an earlier defect, `nit` for a minor one), otherwise as a
  table. Each says what was run, what was observed, the absolute path of the
  screenshot if there is one, and the fix direction.
- Then, separately and as text: the non-reproduced ones (they are not feedback),
  the dismissed ones with their reason, and the areas the subagent could not
  verify.

Ask which ones to fix, by their numbers. The user may also keep a non-reproduced
point. Nothing is fixed without this choice; no point kept: go to step 8.

## 6. Fix in the branch's worktree

- A worktree already holds the branch (`git worktree list`): work there, after
  checking that it is clean. Otherwise, create one next to the main clone:
  `git worktree add <main-clone>.worktrees/<slug> <branch>`. Never fix in the
  main clone or in the review worktree.
- Switch to it with `EnterWorktree` (`path`).
- Fix each kept point following the repository's `CLAUDE.md` and the user's
  guidelines. A test that demonstrated a finding and is worth keeping is carried
  over here, with the fix.
- One commit per topic, message about the *why*, in the repository's commit format.

## 7. Verify under the lock

From the branch's worktree, same sequence as in step 4: `gxlock acquire`,
`gxlock switch`, then:

- replay the reproduction of each fixed point: it must no longer show the wrong
  result (same browser journey, same test);
- run the tests and the lint given by the `CLAUDE.md` on what changed;
- after a build, `gxlock bring`, then review and commit the generated files.

A failure caused by the fixes: `gxlock release`, fix in the worktree, commit, start
over. Restore the data, then `gxlock release`.

## 8. Report and cleanup

- Fixed points: `file:line`, commit, and what the verification showed.
- Points not kept, not reproduced and dismissed, one line each.
- Test and lint results.
- `gxlock status`: the lock must be released.

Remove the review worktree: `ExitWorktree` (`keep`) if you are in it, then
`git worktree remove <path>`, without `--force`. Its throwaway commits go with it.

Do not push: offer the push in one line. Do not conclude that the branch is ready
for review: that is for the user to judge.
