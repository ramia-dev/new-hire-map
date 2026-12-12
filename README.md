# 🗺️ new-hire-map

**Clone a repo. Get the one-page map your team never wrote.**

An agent skill that reads any codebase and writes `NEW_HIRE_MAP.md`: what it does, how it fits together, one real request traced file by file, the commands that actually work, where the landmines are, and who to ask. A new engineer reads it in 10 minutes and ships a first PR the same day.

![new-hire-map running on Flask](docs/demo.gif)

## See real maps

| Repo | Bus factor | Hot zone | Something it found |
|---|---|---|---|
| **[Express](examples/express.md)** | 17 🟢 | `lib/response.js` | Routing isn't in the repo: it lives in the separate `router` package. 7 of the 25 examples have no tests |
| **[Flask](examples/flask.md)** | 1 🔴 | `src/flask/app.py` | Midway through the 3.2 context merge, and `docs/shell.rst` still points to the deprecated `RequestContext` |
| **[Gin](examples/gin.md)** | 11 🟢 | `context.go` | Pooled `Context`s leak across requests if you keep them, and a pool-leak test is still on the TODO list |

Each map was produced by following the skill on that repo and checked line by line against the code.

## Install

**Claude Code** (all your repos):

```bash
curl -fsSL https://raw.githubusercontent.com/ramia-dev/new-hire-map/main/install.sh | bash
```

Just this repo: add `--project`. Any other folder: `--dir <path>`.

**Other agents** (Codex, Cursor, Gemini CLI, anything that reads [Agent Skills](https://agentskills.io)): copy `skills/new-hire-map/` into that agent's skills folder, or tell it:

```
Follow skills/new-hire-map/SKILL.md for this repo.
```

## Use

Open any repo with your agent and say:

```
onboard me to this repo
```

or `/new-hire-map` in Claude Code. Variations:

| Say | Get |
|---|---|
| `/new-hire-map quick` | Vitals card + summary + run commands, in chat only |
| `/new-hire-map deep` | Two traced flows and a longer file guide |
| `/new-hire-map packages/api` | A map of just that part of a monorepo |
| `/new-hire-map for frontend` | A traced flow and first-PR ideas for that role |

## What's in the map

| Section | Why it matters |
|---|---|
| **Vitals** | Age, contributors, **bus factor**, hot zone, landmines. Real numbers from git |
| **In one paragraph** | The explanation you'd give a new teammate at the whiteboard |
| **The big picture** | A Mermaid diagram with real module names (GitHub renders it) |
| **Where things live** | Each important folder, and the kind of task that brings you there |
| **Follow one request** | One real flow, traced hop by hop with `file:line` |
| **Run it** | Install, run, test and lint commands, each with the file it came from |
| **Hot spots & landmines** | Where the team keeps changing code, and where it bites |
| **Words you'll hear** | The domain jargon, defined |
| **Who knows what** | Areas mapped to people, from git history |
| **Your first PR** | Three concrete starter tasks based on real gaps in the code |
| **Open questions** | What the code alone couldn't answer |

## Why it's trustworthy

- **Grounded, not guessed.** A bundled script ([`vitals.sh`](skills/new-hire-map/scripts/vitals.sh)) pulls hard numbers from git: bus factor, churn, TODO markers, owners. The agent links every claim to a file and checks every command against a manifest, Makefile or CI config.
- **Says what it doesn't know.** Anything inferred is marked *(unverified)*, and the map ends with open questions.
- **Read-only and local.** It runs no installs, migrations or network calls. Secret values from `.env` files never go into the map.
- **Fast.** Vitals for Express (6,000+ commits) take under half a second. Bash, git and awk only, on Linux or macOS.

## Ideas for using it

- Commit `NEW_HIRE_MAP.md` and regenerate it each quarter, so onboarding docs never go stale.
- Run it before your first day at a new job.
- Run it on an open-source project before your first contribution.
- Paste the Vitals card into your team chat and talk about that bus factor. 🔴

## Contributing

Run the skill on your favorite open-source repo and open a PR adding the result to [`examples/`](examples/). Bug reports with the repo URL and what the map got wrong are very welcome.

## License

MIT
