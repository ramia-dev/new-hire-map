# 🗺️ New hire map: flask

> Flask is a lightweight WSGI web framework for Python: routing, request/response objects, sessions, templates and a CLI on top of Werkzeug and Jinja.
> Generated 2026-12-12 at commit `49943b5a` by [new-hire-map](https://github.com/ramia-dev/new-hire-map). Facts are linked to files. Anything marked *(unverified)* is a best guess.

## Vitals

```
REPO VITALS · flask
─────────────────────────────────────────
Age          16 years · 5,566 commits
People       855 all time · 6 active this year
Bus factor   1  🔴
Stack        Python ≥ 3.11 · Werkzeug · Jinja · Click · pytest + tox + uv
Size         86 files · 18,427 lines
Tests        49 test files
Hot zone     src/flask/app.py
Landmines    0 TODO/FIXME/HACK
Read time    ~10 min
```

## In one paragraph

A `Flask` object is a WSGI app: a web server calls it with an `environ` dict and gets bytes back. For each request Flask builds a context object (`AppContext`, which **since 3.2 also holds the request**). It pushes that context so `request`, `session`, `g` and `current_app` work as globals, and matches the URL with Werkzeug's router. It then calls your view function and turns whatever the view returned into a `Response`. Code is split in two layers: `src/flask/sansio/` holds the I/O-free core shared with async implementations like Quart, and `src/flask/*.py` adds the WSGI, request-handling and CLI parts on top.

## The big picture

```mermaid
flowchart LR
  WSGI[WSGI server / flask run] --> CALL["Flask.__call__  app.py"]
  CALL --> WSGIAPP["wsgi_app  app.py"]
  WSGIAPP --> CTX["AppContext.push  ctx.py"]
  CTX --> SESS["session interface  sessions.py"]
  CTX --> MATCH["URL match  Werkzeug Map"]
  WSGIAPP --> DISPATCH["full_dispatch_request  app.py"]
  DISPATCH --> VIEW[your view function]
  DISPATCH --> RESP["make_response + process_response"]
  RESP --> WSGI
  CORE["sansio/ core: Scaffold, App, Blueprint"] -.-> CALL
  GLOBALS["globals.py: request, g, current_app"] -.-> CTX
```

## Where things live

| Path | What's there | Touch it when… |
|---|---|---|
| `src/flask/app.py` | `Flask`: WSGI entry, dispatch, error handling, `make_response`, `run`, test client | changing request handling. It's the hottest file |
| `src/flask/sansio/` | I/O-free core (`Scaffold`, `App`, `Blueprint`): routes, hooks, config | registration logic shared with Quart. No I/O or globals allowed (`src/flask/sansio/README.md`) |
| `src/flask/ctx.py` | `AppContext`: push/pop, session loading, URL matching | context lifetime, teardown, "working outside of context" bugs |
| `src/flask/globals.py` | the `request`, `session`, `g`, `current_app` proxies | rarely. Read it to understand the "magic" globals |
| `src/flask/cli.py` | the `flask` command (`run`, `shell`, app discovery) | CLI and app-loading bugs |
| `src/flask/sessions.py` | signed-cookie sessions and the `SessionInterface` | session behavior |
| `src/flask/json/` | JSON provider and tagged serializer | `jsonify`, JSON encoding |
| `tests/` | pytest suite, one file per area (`test_basic.py`, `test_reqctx.py`…) | every change |
| `docs/` | Sphinx docs (`.rst`), the published user guide | every user-facing change |
| `CHANGES.rst` | changelog, newest unreleased version on top | every user-facing change |

## Follow one request

**`GET /` against `tests/test_apps/helloworld/hello.py`**

1. `tests/test_apps/helloworld/hello.py:6`: `@app.route("/")` calls `Scaffold.route` (`src/flask/sansio/scaffold.py:344`), which calls `add_url_rule` (`src/flask/sansio/app.py:606`). That adds the rule to Werkzeug's map (line 654) and stores the view in `view_functions` (line 662).
2. `src/flask/app.py:1679`: the server calls the app, and `__call__` forwards to `wsgi_app`, so middleware can wrap `app.wsgi_app` without losing the app object.
3. `src/flask/app.py:1653`: `wsgi_app` builds an `AppContext` from `environ` and pushes it (`src/flask/ctx.py:416`).
4. `src/flask/ctx.py:439`: during the push, the session is opened first and the URL is matched second (line 444 → `match_request` at line 405). A routing error is stored on the request, not raised yet.
5. `src/flask/app.py:1049`: `full_dispatch_request` sends `request_started` and runs `before_request` hooks. If none returns a value, `dispatch_request` runs.
6. `src/flask/app.py:1021`: `dispatch_request` raises any stored routing error (→ 404/405), then calls your view: `self.view_functions[rule.endpoint](**view_args)`.
7. `src/flask/app.py:1078`: `finalize_request` turns the return value (str, dict, tuple, Response…) into a `Response` via `make_response` (line 1267), then `process_response` (line 1441) runs `after_request` hooks and saves the session cookie (line 1467).
8. `src/flask/app.py:1665`: `response(environ, start_response)` writes the result. The `finally` block pops the context and runs teardown (line 1677).

## Run it

```bash
uv run --locked --no-default-groups --group dev tox run                  # from .github/workflows/tests.yaml (runs the env named in TOX_ENV)
uv run --locked --no-default-groups --group dev tox run -e py3.13       # one Python version; envs listed in pyproject.toml [tool.tox]
uv run --locked --no-default-groups --group dev tox run -e style        # pre-commit hooks (ruff etc.), from pyproject.toml
uv run --locked --no-default-groups --group dev tox run -e typing       # mypy, from .github/workflows/tests.yaml
uv run --group tests pytest tests/test_basic.py                         # fast single-file loop (unverified)
```

Python **≥ 3.11** (`pyproject.toml`). Dependencies are locked in `uv.lock`, so install [uv](https://docs.astral.sh/uv/) first. CI also runs `tests-min` (oldest supported Werkzeug/Jinja/Click…) and `tests-dev` (their `main` branches). A change can pass locally and still fail one of those. A `.devcontainer/` is provided. No services or env vars are needed.

## Hot spots & landmines

**Where change happens** (most-edited by humans in the last 12 months):
- `src/flask/app.py`: 11 changes, most from the 3.2 context merge and the new `ctx` parameters.
- `tests/test_basic.py`: 8 changes.
- `src/flask/sansio/app.py`, `src/flask/helpers.py`, `src/flask/ctx.py`: 5 each.

**Where it bites:**
- **3.2 is mid-migration.** `RequestContext` and `request_ctx` are now deprecated aliases (`src/flask/ctx.py:525`, `src/flask/globals.py:62`), and dispatch methods now take `ctx: AppContext` as their first argument. Older blog posts, extensions and even some docs still describe the old model.
- **Signature shim:** `Flask.__init_subclass__` (`src/flask/app.py:251`) inspects subclasses and rewires methods that use the old signature. If you add a `ctx` parameter to another method, look at this first.
- **`src/flask/sansio/` has rules.** No I/O and no Flask globals (`src/flask/sansio/README.md`). Quart depends on it, so breaking it breaks another project.
- **Big files:** `app.py` (1,686 lines), `cli.py` (1,126) and `src/flask/sansio/app.py` (1,014). Read the docstrings: many methods are public extension points that subclasses override.
- **Behavior changes need a changelog entry** in `CHANGES.rst`. Recent example: `redirect` now defaults to 303 instead of 302.

## Words you'll hear

| Term | Means |
|---|---|
| WSGI | the Python server↔app interface: `app(environ, start_response)` |
| app context | the per-request (or per-CLI-command) state that makes `current_app`, `g`, `request` and `session` work (`src/flask/ctx.py:260`) |
| proxy / `LocalProxy` | the global `request`, `g` etc. objects that look up the active context on each access (`src/flask/globals.py`) |
| endpoint | the name a view is registered under, used by `url_for` (defaults to the function name) |
| blueprint | a group of routes and hooks registered on an app later (`src/flask/sansio/blueprints.py`) |
| sans-I/O | code that never touches sockets or files, so async frameworks can reuse it |
| teardown | callbacks that always run when a context pops, even after errors |

## Who knows what

| Area | Ask |
|---|---|
| everything (`src/`, `tests/`, `docs/`) | David Lord |
| `src/flask/sansio/` | David Lord, pgjones (Quart) |

No CODEOWNERS file. Names are from `git log` over the last 3 years, bots excluded. **Bus factor is 1:** one maintainer wrote 88% of human commits in the last year, so reviews and releases depend on one person's time. Before starting a large PR, open or comment on an issue first and expect review to take a while. The community chat is in `pyproject.toml` `[project.urls]`.

## Your first PR

1. **Bring `docs/shell.rst` up to date with 3.2.** Lines 23-29 still point readers to `RequestContext`, which is now a deprecated alias of `AppContext` (see `docs/api.rst:309`).
2. **Check another doc page against the 3.2 changelog.** Pick one entry in `CHANGES.rst` (e.g. the 303 redirect default) and make sure the user guide and examples match it.
3. **Add a test for the signature shim.** Take a case from `Flask.__init_subclass__` (`src/flask/app.py:251`), such as a string annotation, and check whether `tests/` covers it.

## Open questions

- Is there a preferred quick way to run a single test file outside tox?
- How are deprecations timed: will everything marked "removed in 4.0" go at once?
- The contributing guide lives outside the repo (`docs/contributing.rst` links to palletsprojects.com). Are there Flask-specific rules beyond it?
