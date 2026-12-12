# NEW_HIRE_MAP.md template

Copy this structure exactly. Replace everything in `<angle brackets>`. Remove the HTML comments.
Keep headings and their order. If a section truly has nothing to say, keep the heading and write one honest line (e.g. "No CODEOWNERS file. See *Who knows what* below.").

---

````markdown
# 🗺️ New hire map: <repo name>

> <One sentence: what this repo is, for whom.>
> Generated <YYYY-MM-DD> at commit `<short sha>` by [new-hire-map](https://github.com/ramia-dev/new-hire-map). Facts are linked to files. Anything marked *(unverified)* is a best guess.

## Vitals

```
REPO VITALS · <repo name>
─────────────────────────────────────────
Age          <N years> · <commits> commits
People       <all-time> all time · <12mo> active this year
Bus factor   <N>  <one of: 🔴 1-2  🟡 3-4  🟢 5+>
Stack        <main languages / frameworks>
Size         <source files> files · <source lines> lines
Tests        <test files> test files
Hot zone     <top hot source file>
Landmines    <N> TODO/FIXME/HACK
Read time    ~10 min
```

## In one paragraph

<3-5 sentences. What problem it solves, the main moving parts, and how data or control flows between them. A new hire should be able to repeat this paragraph to someone else.>

## The big picture

```mermaid
flowchart LR
  %% ≤12 nodes, real names. Entry points on the left, storage/external services on the right.
```

## Where things live

| Path | What's there | Touch it when… |
|---|---|---|
| `<path/>` | <what> | <the kind of task that brings you here> |

<!-- 5-10 rows. Only folders/files that matter. Skip boilerplate. -->

## Follow one request

**<Name of the flow, e.g. "GET /users/:id" or "`mytool build`">**

1. `<file:line>`: <what happens>
2. `<file:line>`: <what happens>
3. …

<!-- 4-8 hops. End with where the result goes (response, DB, file, stdout). -->

## Run it

```bash
<install>      # from <source, e.g. package.json "scripts">
<run / dev>    # from <source>
<test>         # from <source>
<lint/format>  # from <source>
```

<Required runtime versions, env vars (names only, never values), services to start (DB, queue), and any gotcha from CI that local runs miss.>

## Hot spots & landmines

**Where change happens** (most-edited in the last 12 months):
- `<file>`: <N> changes. <Why it changes so often, in one line.>

**Where it bites:**
- `<file:line>`: <the FIXME/HACK or risky pattern, and what to be careful about>
- <Largest / most complex files, untested areas, surprising coupling, generated files you must not edit by hand.>

## Words you'll hear

| Term | Means |
|---|---|
| <domain or codebase term found in code/docs> | <plain definition + where it's defined> |

<!-- 4-10 terms. Only words a newcomer would actually trip on. -->

## Who knows what

| Area | Ask |
|---|---|
| `<path/>` | <names from git history / CODEOWNERS> |

<!-- Bus factor note if it's 1-2: say which area depends on one person. -->

## Your first PR

1. **<Small, concrete task>**: <where, and why it's a good first touch>
2. **<…>**
3. **<…>**

<!-- Grounded in real TODOs, missing tests, doc gaps, or small open issues. Not busywork. -->

## Open questions

- <Things the map couldn't determine from the code. Ask a teammate.>
````
