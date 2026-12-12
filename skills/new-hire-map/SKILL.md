---
name: new-hire-map
description: Turns any codebase into a one-page onboarding map (NEW_HIRE_MAP.md) - what it does, an architecture diagram, where things live, one real request traced file by file, verified run/test commands, hot spots, landmines, and who to ask. Use when someone is new to a repo or asks "how does this codebase work", "onboard me", "give me a tour", "where do I start", "explain this repo", or wants onboarding docs.
---

# New Hire Map

Produce **one page** that gets a new engineer from "just cloned it" to "can make a first PR today" in a 10-minute read. Write it to `NEW_HIRE_MAP.md` at the repo root.

The map is only useful if it is true. Every claim points at a real file. Every command was found in the repo, not guessed. When something can't be confirmed, say so.

## Arguments (optional)

- `quick`: only the Vitals card, the one-paragraph summary and "Run it". Print in chat, write no file.
- `deep`: allow up to 2 traced flows and a longer "Where things live".
- A path (e.g. `packages/api`): map only that part of the repo.
- A role (e.g. `for frontend`): pick the traced flow and first-PR ideas for that role.

## Step 1 - Vitals (hard numbers)

Run the bundled script from this skill's folder against the repo root:

```bash
bash <this-skill-folder>/scripts/vitals.sh <repo-root>
```

It is read-only and takes about a second. It reports age, commits, human contributors, bus factor, hot files, active areas, largest files, TODO/FIXME/HACK markers, manifests, scripts, CI and ownership. Use these numbers as they are. Don't recompute or round them in ways that change their meaning. Landmine markers are raw text matches: check the samples and say when they're false positives (e.g. `XXX` inside test data).

If it says the clone is shallow, mention that in the map's Vitals. If the folder is not a git repo, skip the history-based parts and say so.

## Step 2 - Recon (read with a budget)

Read roughly 15-30 files, not the whole repo. In this order:

1. `README`, `CONTRIBUTING`, `ARCHITECTURE`, `docs/` index, any `AGENTS.md`/`CLAUDE.md`.
2. Manifests and build files the script listed (`package.json`, `pyproject.toml`, `go.mod`, `Makefile`, `Dockerfile`, CI workflows). They tell you the real commands.
3. The tree, two levels deep: `git ls-files | cut -d/ -f1-2 | sort -u | head -100`.
4. Entry points: `main`/`bin` in package.json, `cmd/`, `main.go`, `src/index.*`, `app.py`, `manage.py`, `server.*`, route/handler registries, CLI definitions.
5. The top 3-5 **hot files** from Vitals. That's where the team actually works.
6. One test file for the core module, to learn how tests are written and run.
7. `.env.example` or config loaders, to learn the required setup. **Never copy secret values into the map.**

## Step 3 - Trace one real flow

Pick the most representative path through the system: an HTTP request, a CLI command, a background job, or a UI action. For a library, trace a typical public call.

Follow it from entry to result by **reading the code**, not by guessing from names. Record 4-8 hops, each with `path/to/file.ext:line` and one plain sentence about what happens there. This section is the heart of the map, so take the time to get it right.

## Step 4 - Verify before writing

- Every path you mention exists (`git ls-files | grep` or `ls`).
- Every command you list appears in a manifest, Makefile, CI workflow or the docs. Note where it came from.
- Don't run installs, migrations, deploys or anything with side effects unless the user asks. Read-only commands are fine.
- Mark anything you inferred but could not confirm with *(unverified)*.
- People: use names from git history or CODEOWNERS only. No emails.

## Step 5 - Write NEW_HIRE_MAP.md

Follow `references/template.md` exactly: the section order and headings are part of what makes maps recognizable across repos.

Rules:
- **One page.** Aim for 120-200 lines. Cut adjectives before cutting facts.
- Plain, specific language. No marketing ("robust", "powerful", "seamless").
- The diagram is Mermaid, at most 12 nodes, with real module or folder names.
- Landmines are honest but never mocking. Describe the risk, not the people.
- Monorepo: map the top-level packages and how they relate, then offer a deeper map for any package.
- If `NEW_HIRE_MAP.md` already exists, update it in place and keep any section marked `<!-- keep -->`.

## Step 6 - Hand off

In chat, print only:
1. The Vitals card (the fenced block from the map).
2. One line: where the file was written.
3. One question: which area they want a deeper map of.

Don't repeat the whole map in chat.
