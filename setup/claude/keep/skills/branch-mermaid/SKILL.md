---
name: branch-mermaid
description: >-
  Draws the architecture a branch introduces as a Mermaid diagram rendered to a PNG:
  one box per folder with its responsibility, the classes in it with their role,
  contracts and their implementations, who calls whom, the existing code and the
  external services it relies on. The image and its `.mmd` source are written to a
  temporary scratchpad folder and sent to the user; nothing in the repository is
  touched. Argument: a branch or a ticket key (`/branch-mermaid SCRUM-123`),
  otherwise the current branch. Use when the user invokes `/branch-mermaid`, asks
  "fais le schéma de l'architecture de la branche", "un graph mermaid de ce que
  propose la branche", "représente l'organisation du code de ma branche".
disable-model-invocation: true
---

This skill **modifies nothing** in the repository: no file, no git, no data. Its only outputs are a PNG and its
Mermaid source in a temporary folder.

The diagram answers one question for a reader who has not opened the diff: **how is the code this branch adds
organized, and what is each part responsible for?** It is not a call graph of every method, nor a diff summary.

## 1. Pin down the target

- **Branch**: the argument.
  - A ticket key (`SCRUM-123`): `git fetch origin`, then `git branch -a --list '*<key>*'`. One branch: take it.
    Several: ask which one. None: say so and stop.
  - No argument: the current branch. If it is `master`, `develop` or another protected branch, stop.
- **Base**: the destination of the branch's pull request when one exists (Tower
  `search_repository_pull_requests`, `repository` = the `origin` remote's name without workspace or `.git`).
  Otherwise, among `origin/master`, `origin/develop` and the `origin/feature/*` branches, the one giving the fewest
  commits: `git rev-list --count $(git merge-base origin/<candidate> <branch>)..<branch>`.
- Uncommitted changes in the checkout of the branch are left out: the diagram describes commits. Say so if there are
  some.

Announce the branch, the base and the number of commits in one line.

## 2. Understand the architecture

Read, do not guess:

- `git diff --stat origin/<base>...<branch>` and `git log origin/<base>..<branch>` for the shape of the change.
- Every **added or substantially changed source file** in full: classes, interfaces, abstract classes, traits,
  enums, config files that hold behaviour (prompts, settings, routes). Tests, docs, generated files, lock files and
  build output only matter if they reveal a structure the code does not.
- The **existing code** the new code calls or extends, enough to name it and its role; and the **external services**
  it talks to (HTTP APIs, queues, storage).

From that, write down, before drawing:

1. The folders that hold the new code, each with **one responsibility** in a few words.
2. In each folder, the classes that matter, each with **one or two lines of role** (what it decides or does, not its
   method list). Value objects and exceptions can be grouped in a single node.
3. The **contracts**: interfaces and abstract classes, and which classes implement or extend them.
4. The **entry point(s)**: where a caller (controller, component, job, command, or "integration to come") enters.
5. The **dependencies**: who calls whom, inside the branch, toward existing code, toward external services.

For a large branch, delegate this reading to an `Explore` subagent with the file list and this section as brief,
and keep only its conclusions.

## 3. Write the Mermaid

`flowchart TB`, with these conventions so every diagram reads the same way:

- **One `subgraph` per folder**, titled `"<path> — <responsibility>"`. Nest only when a sub-folder carries a distinct
  responsibility.
- **One node per meaningful class**: `"<b>ClassName</b><br/>role on one or two short lines"`. Bold for the classes
  a reviewer should read first (entry point, orchestrator, contract).
- **Interfaces** as a hexagon: `{{"«interface» Name<br/>main methods"}}`.
- **Arrows**: solid `-->` for "calls / uses", dotted `-.->` from a contract or base class to what implements or
  extends it. No arrow labels unless the relation is not obvious.
- **Existing code** the branch relies on goes in a grey subgraph titled with where it comes from (`Existant`, or the
  base branch name). **External services** in their own grey subgraph.
- **A not-yet-built caller** is a node in its own colour, marked as such ("intégration à venir").
- **Labels in the user's language**, class and file names as they are in the code. Always quote labels; use
  `<br/>` for line breaks, never parentheses or `:` unquoted.
- **At most about 25 nodes.** Beyond that, merge leaf classes of the same role into one node, or drop what does not
  change the reader's picture. Leave out tests, docs, config wiring and migrations unless they are part of the
  architecture (a versioned prompt folder is; a service provider line is not).
- Colours, by role, appended at the end. They are the accent tokens of Bitbucket's dark mode (Atlassian design
  tokens, `atlassian-dark` theme): `background-accent-*-subtler` fill, `border-accent-*` stroke, `text-accent-*`
  text.

```
    classDef entry fill:#533F04,stroke:#CF9F02,color:#EED12B
    classDef feature fill:#123263,stroke:#4688EC,color:#8FB8F6
    classDef common fill:#164B35,stroke:#2ABB7F,color:#7EE2B8
    classDef model fill:#48245D,stroke:#BF63F3,color:#D8A0F7
    classDef ext fill:#303134,stroke:#7E8188,color:#A9ABAF
```

`entry` for the caller, `feature` for the code specific to the feature, `common` for code meant to be reused by
other features, `model` for interchangeable implementations behind a contract, `ext` for existing code, external
services and non-code resources. Rename or drop classes that do not apply.

## 4. Render

Work in a folder of the session's scratchpad: `<scratchpad>/branch-mermaid/<slug>/`, where `<slug>` is the ticket
key, otherwise the branch name with `/` replaced by `-`. Never in the repository.

1. Write the source to `architecture.mmd`.
2. Find a local browser for Puppeteer (`google-chrome`, `chromium`, `chromium-browser`), and write
   `puppeteer.json`:
   ```json
   {"executablePath": "<path of the browser>", "args": ["--no-sandbox"]}
   ```
3. Write `config.json`, the dark theme for everything the `classDef` lines do not colour (background, subgraphs,
   arrows, titles), from the same Atlassian dark tokens (`surface`, `surface-raised`, `text`, `text-subtle`):
   ```json
   {
     "theme": "base",
     "themeVariables": {
       "darkMode": true,
       "background": "#1F1F21",
       "primaryColor": "#242528",
       "primaryBorderColor": "#7E8188",
       "primaryTextColor": "#CECFD2",
       "clusterBkg": "#242528",
       "clusterBorder": "#4B4D51",
       "titleColor": "#CECFD2",
       "lineColor": "#A9ABAF",
       "edgeLabelBackground": "#242528",
       "textColor": "#CECFD2"
     }
   }
   ```
4. mermaid-cli runs through `npx`. If `@mermaid-js/mermaid-cli` is in neither a global install nor the npx cache
   (`ls ~/.npm/_npx/*/node_modules/@mermaid-js/mermaid-cli`), its first run downloads about 50 MB from the npm
   registry: **ask the user before running it**. Never fall back to an online renderer (mermaid.live, mermaid.ink,
   Kroki): it would send the code structure to a third party.
5. Render:
   ```bash
   npx -y @mermaid-js/mermaid-cli -i architecture.mmd -o architecture.png -p puppeteer.json -c config.json -s 2 -b '#1F1F21'
   ```
   `-s 2` doubles the resolution; there is no `--width` option. Without a local browser, set nothing and let
   Puppeteer download its own, after asking, since that is another download.
6. **Look at the PNG** with the image reader before sending it. Fix and render again if a label is cut, two boxes
   overlap, an arrow crosses the whole diagram for nothing, or the diagram is too tall to read: reorder the nodes
   and subgraphs (Mermaid lays them out in declaration order), shorten labels, or switch a dense part to
   `direction LR`.

## 5. Deliver

- Send `architecture.png` and `architecture.mmd` with `SendUserFile`, the PNG first.
- In the message, in the user's language:
  - the full absolute paths of both files;
  - how to read it, in a few lines: the entry point, the main path through the boxes, what dotted and solid arrows
    mean;
  - anything the diagram deliberately leaves out (tests, a sub-folder merged into one node);
  - the command to render again after editing the `.mmd`, run from the same folder.
- The scratchpad is temporary: say so in one line, so the user copies the files if they want to keep them.

## Do not

- Do not write, commit or push anything in the repository; do not add the diagram to a PR or a doc unless asked.
- Do not draw from commit messages or file names alone: every box comes from code you read.
- Do not invent a relation to make the diagram look tidier, nor drop one that shows a real coupling.
- Do not use an online renderer.
