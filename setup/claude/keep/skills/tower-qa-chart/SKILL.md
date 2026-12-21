---
name: tower-qa-chart
description: >-
  Full Playwright QA pass on one feature of the local stack, charted as the user's
  journey: every gesture the user can make (type, select, click, pick, wait, leave)
  is a step, every choice the screen offers at that step is explored, every input
  on all its value classes (empty, bounds ±1, invalid formats, special characters,
  injection...). Only what a user can do on screen is played: no cache, data or
  request tampering. Each choice ends in an expected result (from the ticket and
  the code, or "to validate") next to the actual one; the nominal choice carries
  the journey on to the next step. The paths are played in parallel by up to four
  subagents, one Playwright script each, on fully isolated accounts. The classes
  are merged into one branch per distinct state, with eliminatory conditions, and
  the journey becomes a flowchart in Tower, for the developers and the product team
  to validate the actual results. Argument: a ticket key, optionally followed by
  the feature to cover (`/tower-qa-chart SCRUM-123 formulaire de création de
  client`). Use when the user invokes `/tower-qa-chart`, asks "fais une passe QA
  complète de", "explore tous les cas limites de ce formulaire", "arbre de
  possibilités de la fonctionnalité", "flow chart QA dans Tower".
---

# QA pass charted in Tower

A QA pass that only checks what the ticket asks for misses exactly the cases that
break in production. Here the agent follows **the user's journey through the
feature**, and at every step explores every choice the screen offers, then lays
what really happens next to what should happen.

**The chart is a journey, not a list of data states.** A step is a gesture the user
makes (`Saisir une désignation`, `Cliquer sur ✦`, `Choisir une action`,
`Appliquer`); a decision is the choice the user makes at that point, or the answer
the screen gives. The nominal choice carries the journey on to the next step; the
others end in a result block holding the expected result and, when it diverges,
the actual one. Developers and the product team read it top to bottom as a user
would use the feature: green leaves match, red ones diverge, and blue ones have no
expected result yet, for them to settle.

**The scope is what the user can do through the UI**: type, paste, pick, tick,
click, navigate, wait, in every combination the screen offers. A state the user
cannot reach from the screen is out of scope: never clear or fill a cache, never
change data in the database, never call the API directly, never alter the page with
JavaScript, never fake a delay, to produce a path.

The agent knows the expected result only partially (ticket, PR, code). It never
fills a gap with a guess: an unknown expected result is a question for the team,
and the chart says so.

The pass is long. Announce the target and the journeys found (step 2) before
starting to explore. The paths are played in parallel by up to four subagents, each
with its own Playwright script and its own isolated accounts.

## 1. Pin down the target

- **Specification**: when the conversation is attached to a Tower sprint holding
  the page `<key> — Requirements` (A) and the diagram `<key> — Architecture` (B), read
  both (`get_doc_page`, `get_diagram`). Their rules, acceptance criteria and
  accepted gaps are the first source of expected results, cited as
  `<key> — Requirements, <section>` or `<key> — Architecture, <node id>`.
- **Ticket**: the key in the argument. Read it through the Tower MCP
  (`get_jira_issue`, attachments with `get_jira_attachment` when they hold
  mock-ups or specifications), with its comments.
- **Feature**: the rest of the argument. Without it, take the feature the ticket
  describes. If the ticket covers several unrelated features, ask which one to
  cover: one pass, one feature.
- **Repository and branch**: the main clone is the first entry of
  `git worktree list`. `git fetch origin`, then `git branch -a --list '*<key>*'`.
  One branch: take it. Several: ask. None: ask whether to test the base branch
  as it is.
- **Pull request**: `search_repository_pull_requests` (`repository` = the `origin`
  remote's name without workspace or `.git`, `branch`). Its description and
  comments are a source of expected results too.

## 2. Map the journeys

Before touching the browser, read the code (`git diff origin/<base>...<branch>` and
the files it touches, in full) and the ticket, and write down how a user goes
through the feature.

- **The main journey**: the nominal path, gesture after gesture, from the screen
  where the user starts to the moment the feature has done its job (the document
  saved, the message sent). Each gesture is a step, named in the imperative, as the
  user would say it: `Ouvrir un nouveau devis`, `Saisir une désignation`,
  `Sélectionner une partie du texte`, `Cliquer sur ✦`.
- **At each step, the choices the screen offers**: every input (and its
  constraints, from every layer: HTML attributes, front-end validation, back-end
  rules, column length, business rules), every button, option, menu entry and
  keyboard shortcut, and the gestures the user can make instead of the expected
  one: cancel, close, press Escape, click elsewhere, double-click, go back, reload,
  leave the page, open another tab, act again while it loads. A constraint present
  in one layer and missing in another is a lead: note it.
- **The answers of the screen**: where the application responds with one of several
  outcomes (a proposal, an error, a refusal, nothing to change), the response is a
  decision of its own, placed where the user sees it.
- **The entry variants**: other screens hosting the same feature (other document
  types, another editor, a legacy page) are a first choice of the main journey.
- **The secondary journeys**: what changes the feature from elsewhere in the UI (a
  setting, an admin switch, a beta flag, a quota reached) is a journey of its own,
  with its own root: `Désactiver l'assistant dans les paramètres` →
  `Ouvrir un nouveau devis` → result. Only through screens the user, or an admin
  user, really has.
- **The preconditions**: account, rights, data that must exist for each journey.

Announce the journeys as a short outline (steps in order, the choices at each) and
the number of paths they give, then start without waiting.

## 3. Derive the classes of each choice

Every choice of every step is explored, the steps before it played along the
nominal path. The classes of an input come from the catalogue below, kept only when
they apply, and bounded by the constraints found in step 2 (a `max:255` gives 254,
255 and 256 characters).

| Choice | Classes |
|---|---|
| Every input | empty; only spaces; leading and trailing spaces; nominal; value pasted rather than typed |
| Text | 1 character; max − 1, max, max + 1; very long (10 000); accents and unicode (`é`, `ß`, emoji, RTL text); special characters (`' " < > & ; \ /`); HTML (`<b>x</b>`, `<script>alert(1)</script>`); SQL fragment (`' OR 1=1 --`); line breaks; zero-width and non-breaking spaces |
| Number | 0; negative; min − 1, min, max, max + 1; decimal with `.` and with `,`; many decimals; scientific notation (`1e3`); very large; letters |
| Email, phone, URL, code (SIRET, IBAN...) | valid; valid in an unusual form (uppercase, `+` alias, international format); one character off; wrong checksum; surrounding spaces |
| Date, time | today; past; future; bounds; 29 February on a leap and a non-leap year; impossible date (31/04); other format; start after end |
| Select, radio, menu | each option; no choice; closing without choosing; changing the choice after filling the fields it reveals |
| Checkbox, flag | checked; unchecked; toggled several times before going on |
| Text selection | none (cursor only); below the minimum; part of a word; across paragraphs; everything; over the maximum |
| File | accepted type; refused type; renamed extension; empty file; over the size limit; name with spaces and unicode |
| Every step | the expected gesture; Escape; click elsewhere; double-click; keyboard instead of mouse; go back; reload; leave the page |
| A wait (loading, sending) | wait; cancel; click again; act elsewhere on the page; leave the page |
| A submit | submit; submit with Enter; double submit; back then resubmit; same record twice (uniqueness) |

A class the front refuses (a `maxlength` that stops typing, a disabled option) is
recorded as such: what the user sees is the actual result. It is not forced past
the front.

**Where the journey goes on.** A class either ends the journey (an error, a
refusal, a cancel: its expected and actual results are a leaf) or leads to a screen
with choices of its own, which are explored in turn. The nominal class always goes
on. Another class goes on only when its screen offers choices the nominal path did
not (the "nothing to change" bar can be closed three ways); when it leads back to a
screen already mapped, it **joins** it instead of repeating it.

## 4. Plan the tree and split it into lots

The main agent writes the whole tree before anything is played, in
`<scratchpad>/tower-qa-chart/<key>/tree.json`. Only `actual` and `verdict` stay
empty: the lots fill them.

```json
{
  "ticket": "SCRUM-123",
  "feature": "Enrichissement IA d'une désignation",
  "branch": "feature/SCRUM-123-designation",
  "commit": "abc1234",
  "journeys": [
    {
      "id": "saisie",
      "label": "Corriger une désignation",
      "preconditions": "Compte avec droits de vente, société dans la bêta",
      "start": "ouvrir-devis"
    }
  ],
  "nodes": [
    {"id": "ouvrir-devis", "type": "step", "label": "Ouvrir un nouveau devis", "url": "/quotes/create", "next": "saisir"},
    {
      "id": "saisir",
      "type": "choice",
      "label": "Saisir une désignation",
      "constraints": "front : bouton grisé au-delà de 5 000 caractères ; back : required, max:5000",
      "lot": 1,
      "classes": [
        {
          "id": "saisir-5001",
          "label": "5 001 caractères",
          "value": "phrase répétée jusqu'à 5 001 caractères",
          "gesture": "Saisie au clavier, puis survol de ✦",
          "expected": {"text": "Bouton grisé, popover « 5000 caractères maximum »", "source": "SCRUM-123, critère 2"},
          "actual": {"text": "Bouton grisé, popover avec le nombre de caractères", "screenshot": "lots/1/screenshots/saisir-5001.png"},
          "verdict": "matches"
        },
        {
          "id": "saisir-nominal",
          "label": "Texte avec des fautes",
          "value": "Pose du carlage dans la sale de bain",
          "gesture": "Saisie au clavier",
          "next": "cliquer-assistant"
        }
      ]
    },
    {"id": "cliquer-assistant", "type": "step", "label": "Cliquer sur ✦", "next": "choisir-action"}
  ]
}
```

- `step`: a gesture with no choice to explore, followed by `next`.
- `choice`: a gesture with several possible choices, or a `response` (same shape,
  `"type": "response"`) for an answer of the screen; its `classes` are the paths
  explored from there. A class with `next` goes on to that node (an existing node
  id to join it); without `next`, it ends.
- A class that goes on may still have an `expected` result at that point (the
  proposal is shown): the journey goes on after it.
- `expected.source` says where the expected result comes from: a ticket criterion,
  a PR comment, a validation rule at `file:line`. A result read in the code is an
  expected result only when the code clearly states an intent (a validation
  message, a business rule); the code's behaviour is never its own expectation.
- Without a source, `expected` is `{"text": "À valider", "source": null}`.
- An expected result that comes from a ticket names its key in the chart's text
  (see step 9), so a reader can trace the requirement without opening the
  description.
- `verdict`: `matches`, `diverges`, `to-validate` (no expected result), or
  `blocked` (the path could not be played, with why in `actual.text`).
- An error, a crash, a console error or a failed request is an actual result:
  record the message, the HTTP status and the console line.

**Lots**: a class is played on its own, from the start of its journey along the
nominal path, so any choice can go to any lot. Split the choices into at most **4
lots** of about the same number of classes, keeping a choice's classes together,
and write the lot number on each choice. Fewer than about 20 classes: a single lot.

## 5. Prepare the stack and the isolated environments

Everything from here runs on the **local stack only**: never preprod or
production, no real payment, no email to a real address.

1. `gxlock acquire`. Stack busy: wait in the background with `Monitor`
   (`until gxlock acquire; do sleep 30; done`). An orphan lock is forced only if
   the user asks. The main agent holds the lock until the end of step 7; the lots
   never touch it.
2. `gxlock switch` from a worktree on the branch (detached, next to the main clone:
   `git worktree add --detach <main-clone>.worktrees/<key>-qa <branch>`). Check
   that a file changed by the branch is up to date in the container; reinstall if
   a lockfile changed; build the front end following the repository's rules if the
   branch touches it, then `gxlock bring` and discard the generated files.
3. **Playwright**: use the repository's own `@playwright/test` when it has one.
   Otherwise install it in `<scratchpad>/tower-qa-chart/<key>/` with a browser;
   the first install downloads the package and a browser from the internet: ask
   the user before running it.
4. **One isolated environment per lot.** Lots run at the same time on the same
   stack, so each one is **completely decoupled** from the others: its own
   temporary user accounts and, when the application scopes data by organisation
   (company, tenant, workspace, team), its own temporary organisation, with the
   rights the preconditions require. A lot never reads or writes a record of
   another lot, and a setting a path changes only affects its own organisation.
   - Create them with what the repository provides for test accounts (a skill, a
     seeder, a documented command), otherwise through the application's own
     sign-up screens. This is setup, not a path: the UI-only rule applies to the
     paths, not to the environment they start from.
   - Name everything after the lot (`qa-<key>-lot2`), so that leftovers are easy to
     spot and remove.
   - Write each lot's base URL, accounts and organisation in
     `lots/<n>/environment.json`, and every record created in
     `cleanup.json`. Credentials stay in these files, never in a message.

## 6. Play the lots in parallel

**One lot = one subagent = one script.** Launch one subagent per lot, all in the
same message: `Agent` tool, `subagent_type: general-purpose`,
`run_in_background: true`, never `fork` (the conversation is useless to them and
costly). While they run, do not play paths yourself and never announce a result
before its notification.

Brief, to copy while replacing the `<…>`:

```markdown
You play lot <n> of a QA pass on the local stack, with a Playwright script. Other lots run at the same time on the same stack, each with its own accounts and organisation.

## Inputs

- The journeys: `<absolute path>/tree.json`. Your lot: the choices with `"lot": <n>`, and all their classes. Do not change that file.
- Your environment (base URL, accounts, organisation): `<absolute path>/lots/<n>/environment.json`. Use nothing else.
- Playwright: `<how to run it: the repository's install or the scratchpad's>`.
- The application: <the stack in one line, the pages of the feature, the code files of the feature>.

## What to write

`<absolute path>/lots/<n>/lot.spec.ts`, a single script for the whole lot:

- One `test()` per class, named after the class id. Each test starts from a fresh browser context, logged in with the lot's account (log in once in a `beforeAll` or a setup project and reuse its `storageState`).
- A test walks the journey from its `start`: every node before the class's choice is played along the nominal path (the class of each choice that has a `next` leading towards it), then the class's own gesture.
- Gestures go through the UI only: type, paste, pick, tick, click, navigate, wait. Never call the API, never change data, a cache or the page with JavaScript, never fake a delay.
- A test **observes**, it does not assert the expected result: a divergence is a result, not a failure. It records, with `testInfo.attach`, a JSON `actual` (visible messages, final URL, what the screen shows was saved, console errors, failed requests with their status) and a full-page screenshot in `lots/<n>/screenshots/<class id>.png`.
- Find the locators from the code of the feature (`getByRole`, `getByLabel` first). When unsure, run a short probe script that opens the page and prints `page.locator('body').ariaSnapshot()`.

## Running

- Run only your script, with `--workers=1` and the JSON reporter to `lots/<n>/results.json`.
- A test that fails because of the script (a wrong locator, a timing issue) is fixed and run again. A test that fails because the UI really does not allow the gesture is a result: record it as such, after checking with a probe that the element is really missing or disabled.
- You may read the local database read-only to see what was saved, never write to it.

## Constraints

- Local stack only. Do not touch git, `gxlock`, the other lots' folders, accounts or organisations, nor any file outside `lots/<n>/`.
- Every record you create through the UI goes in `lots/<n>/created.json` (type, identifier), for the cleanup.

## Output

Write `lots/<n>/actuals.json`: for each class id of your lot, `actual` (`text`, `screenshot`) and `verdict` (`matches`, `diverges`, `to-validate` when the expected result is "À valider", `blocked` with the reason). Then answer in a few lines: number of classes played, per verdict, and anything you could not play and why.
```

Once every lot has reported:

1. Check each `lots/<n>/actuals.json` against `results.json`: every class has a
   result and a screenshot. Replay a missing one by asking that lot's subagent
   (`SendMessage`), not by playing it yourself.
2. Merge the lots' results into `tree.json`.

## 7. Consolidate the classes into branches

Every class is played, but the chart does not draw one branch per class: **one
branch = one distinct state**. Many classes end in the same state (twenty valid
texts all give a proposal); drawn one by one, they bury the few branches that
matter.

In `tree.json`, give each `choice` and `response` a `branches` list, built from its
played classes:

```json
"branches": [
  {
    "id": "saisir-trop-long",
    "condition": "Plus de 5 000 caractères",
    "classes": ["saisir-5001", "saisir-10000"],
    "expected": {"text": "Bouton grisé, popover « 5000 caractères maximum »", "source": "SCRUM-123, critère 2"},
    "actual": {"text": "Bouton grisé, popover avec le nombre de caractères", "screenshots": ["lots/1/screenshots/saisir-5001.png"]},
    "verdict": "matches"
  },
  {
    "id": "saisir-reste",
    "condition": "Tout le reste",
    "classes": ["saisir-nominal", "saisir-colle", "saisir-speciaux"],
    "next": "cliquer-assistant"
  }
]
```

- **Same state, same branch.** Two classes share a branch when the user ends up in
  the same state (same screen, same message, same saved data), they have the same
  expected result **and** the journey goes on to the same node (or ends). Wording
  details of a message, or the value echoed back, do not make a new state.
- **A different expected result is a different branch**, even for the same actual
  state: a forbidden content answered by « Aucune erreur détectée » is not in the
  same branch as a correct text answered the same way, since one should have been
  blocked.
- **Conditions are eliminatory**, read in order like an `if / else if`: each branch
  applies to what the branches before it left. Put the most specific conditions
  first, and end with `Tout le reste` when the remaining classes share a state. A
  condition names what the user does or enters (`Plus de 5 000 caractères`,
  `Appuyer sur Échap`), not the list of values tried; those stay in `classes` and
  in the node's description.
- **A result that changes between two runs of the same class is not a state.**
  Before splitting a branch on a result that has no visible cause (an AI answer, a
  timing), ask the lot's subagent to replay the class. If it varies, keep a single
  branch and record the class as non-deterministic in its description, with what
  was observed each time.
- A branch keeps the screenshots of its classes that best show the state (one or
  two), and the verdict of its classes: classes of one branch cannot have different
  verdicts, since they share the state and the expected result.

Once the branches are settled, delete everything in `cleanup.json` and the lots'
`created.json`, then the temporary accounts and organisations. Check that the main
clone is clean, then `gxlock release`. The lock is never held during a question to
the user.

## 8. Review the branches with the user

Before drawing anything in Tower, present the journeys from `tree.json`:

- the outline of each journey (its steps in order), the number of classes played
  and of branches they gave, and how many branches `matches`, `diverges`,
  `to-validate`, `blocked`;
- the `diverges` branches first, each with the step where it happens, its
  condition, the expected result and its source, the actual result, the classes it
  covers and the screenshots' absolute paths;
- the `to-validate` branches, grouped by step: these are the questions for the
  team;
- the non-deterministic classes;
- the choices or classes left out, and why.

Ask whether to create the chart in Tower as is. The user may correct an expected
result, merge or split a branch, or drop one first: change `tree.json` accordingly.

## 9. Create the flowchart in Tower

Only now, once, with the tool `create_diagram` of the Tower MCP (the server that
offers it, `tower` or `tower_dev`; if none does, say so and stop, leaving
`tree.json` as the deliverable). Read `get_diagram_format` first for the limits.

Mapping from the tree, flowchart nodes only:

| Tree | Node | Label |
|---|---|---|
| journey | `step` | `<journey label>` ; description: preconditions, branch and commit |
| `step` node | `step` | the gesture, in the imperative (`Cliquer sur ✦`) ; description: URL, what the user must see before |
| `choice` node | `decision` | the gesture and its question (`Saisir une désignation ?`) ; description: its constraints per layer |
| `response` node | `decision` | what the screen answers (`Réponse affichée ?`) |
| branch | edge from its `decision` | `<n>. <condition>`, numbered in the order of evaluation |
| branch's results | `result` | no label; `expected`: the expected text, followed by the ticket key in parentheses when its source is a ticket (`Bouton grisé, popover « 5000 caractères maximum » (SCRUM-123)`); `actual`: the actual text, **only when the verdict is not `matches`**; `challenge: true` when the verdict is `to-validate` (no expected result); description: the source of the expected result, the classes covered with the value of each, screenshot paths, console or HTTP errors, non-deterministic results |

- Edges: journey → its `start`; a `step` → its `next`; a `decision` → each branch's
  `result`, labelled with the condition. A branch that goes on links its `result`
  to its `next` node, or the `decision` directly to it,
  labelled with the condition, when it has no result to check at that point. A
  branch that joins an existing node links to that node: never draw a node twice.
- Write the nodes and edges in the journey's order, and the edges of each decision
  in the order of evaluation: the editor lays the branches out from left to right
  in the document's order.
- The editor colours a result from its fields: green when `actual` is empty or
  matches `expected` (case and whitespace ignored), red when they differ, blue
  when `challenge` is set. A `blocked` branch is a divergence: `actual` starts
  with `Bloqué :` and says why the path could not be played.
- Labels stay short (one line); the details go in the description.
- Ids are stable slugs from the tree (`saisir`, `saisir-trop-long`), so a later
  pass can update the same chart.
- No `layout`: the editor places the nodes.
- Title: `QA <key> — <feature>`.
- Beyond 300 nodes or 600 edges, one diagram per journey, or per part of the main
  journey, titled `QA <key> — <feature> (<n>/<total>)`; a part that starts mid-way
  opens with a `step` saying where it picks the journey up.

`create_diagram` is a write: invoking this skill and the user's answer in step 8
are its confirmation.

## 10. Deliver

In the user's language:

- the Tower diagram(s): title and id;
- the counts of classes and branches per verdict, then the `diverges` branches in
  one line each, with their step;
- the `to-validate` questions, ready to forward to the product team;
- the absolute path of `tree.json`, of the scripts and screenshots of each lot
  (`lots/<n>/`), which replay the pass after a fix, and that the scratchpad is
  temporary;
- `gxlock status`: the lock must be released.

Remove the QA worktree (`git worktree remove <path>`, without `--force`).

## Do not

- Do not test anything outside the local stack.
- Do not produce a path any other way than through the UI: no cache, database,
  API or JavaScript tampering, no simulated delay.
- Do not chart data states detached from the journey: every decision sits at the
  step where the user meets it.
- Do not write an expected result without a source, nor take the code's behaviour
  as its own expectation.
- Do not create or update the Tower diagram before step 9, nor more than once per
  pass: the tree is built locally.
- Do not fix the code: this skill reports, the fix is another task.
- Do not leave test data in the dev database when it can be removed, temporary
  accounts and organisations included.
- Do not let two lots share an account, an organisation or a record.
