# 🗺️ New hire map: express

> Express is the minimal HTTP web framework for Node.js: it wraps Node's `http` server with routing, middleware and request/response helpers.
> Generated 2026-12-12 at commit `43fca52d` by [new-hire-map](https://github.com/ramia-dev/new-hire-map). Facts are linked to files. Anything marked *(unverified)* is a best guess.

## Vitals

```
REPO VITALS · express
─────────────────────────────────────────
Age          17 years · 6,186 commits
People       398 all time · 42 active this year
Bus factor   17  🟢
Stack        JavaScript (CommonJS) · Node.js ≥ 18 · Mocha
Size         142 files · 22,046 lines
Tests        92 test files
Hot zone     lib/response.js
Landmines    0 TODO/FIXME/HACK
Read time    ~10 min
```

## In one paragraph

`require('express')()` returns a plain function `(req, res, next)` that you hand to `http.createServer`. Each request goes through `app.handle`, which upgrades Node's raw `req`/`res` with Express helpers (by swapping their prototypes). It then passes them to a **router that lives in a separate npm package** (`router`). The router runs your middleware and route handlers in order. Those handlers answer through helpers like `res.send` and `res.json`, defined in `lib/response.js`. Almost everything else (body parsing, static files, cookies, ETags) is delegated to small single-purpose npm packages, and this repo is mostly the glue.

## The big picture

```mermaid
flowchart LR
  HTTP[Node http.Server] --> APP["app()  lib/express.js"]
  APP --> HANDLE["app.handle  lib/application.js"]
  HANDLE --> PROTO["req/res prototypes  lib/request.js + lib/response.js"]
  HANDLE --> ROUTER["router (npm package)"]
  ROUTER --> MW[your middleware]
  ROUTER --> ROUTE[your route handler]
  ROUTE --> RES["res.send / res.json / res.render"]
  RES --> VIEW["lib/view.js → template engine"]
  RES --> HTTP
  HANDLE -. no match / error .-> FINAL["finalhandler (npm)"]
```

## Where things live

| Path | What's there | Touch it when… |
|---|---|---|
| `lib/express.js` | `createApplication()` and the public exports (`Router`, `json`, `static`…) | adding or changing a top-level export |
| `lib/application.js` | the `app` object: settings (`app.set`), `use`, verbs (`app.get`…), `render`, `listen` | changing app-level behavior or a setting |
| `lib/response.js` | `res.send`, `json`, `redirect`, `sendFile`, `cookie`, `format`… | most bug fixes. It's the hottest file |
| `lib/request.js` | getters on `req`: `query`, `ip`, `hostname`, `fresh`, `accepts`… | anything about reading the incoming request |
| `lib/view.js` | template lookup and engine loading for `res.render` | view/template resolution bugs |
| `lib/utils.js` | ETag, query-parser and trust-proxy compilers | changing how a setting is interpreted |
| `test/` | one Mocha file per API (`res.send.js`, `app.use.js`…) | every change. Find the file named after the method |
| `test/acceptance/` | end-to-end tests that boot each app in `examples/` | changing an example |
| `examples/` | 25 small runnable apps (`node examples/hello-world`) | learning the API, or documenting a feature |
| `History.md` | the changelog, newest release on top | every user-facing change *(convention, unverified)* |

## Follow one request

**`GET /` against `examples/hello-world`**

1. `examples/hello-world/index.js:7`: `app.get('/', …)` registers the handler. `app.get` calls `this.route(path)` (`lib/application.js:478`), which hands off to `this.router.route` in the external `router` package.
2. `lib/application.js:599`: `app.listen` calls `http.createServer(this)`. The app *is* the request listener.
3. `lib/express.js:38`: Node calls the app function, which calls `app.handle(req, res, next)`.
4. `lib/application.js:154`: `app.handle` creates a `finalhandler` as the fallback for 404s and errors, then sets `X-Powered-By` (line 161).
5. `lib/application.js:169`: `Object.setPrototypeOf(req, this.request)` (and the same for `res`). This is the moment `req.query`, `res.send` and the rest become available.
6. `lib/application.js:177`: `this.router.handle(req, res, done)` runs matching middleware and routes. **This code is in `node_modules/router`, not this repo.**
7. `lib/response.js:126`: the handler's `res.send('Hello World')` picks a Content-Type. Objects are routed to `res.json` instead (line 156).
8. `lib/response.js:162`: it computes the ETag via the `etag fn` setting, checks `req.fresh` and turns the response into a 304 if the client's cache is current (line 196), then `this.end(chunk, encoding)` (line 218) writes the response.

## Run it

```bash
npm install             # from Readme.md "Running Tests"
npm test                # from package.json "scripts" (mocha, test/ + test/acceptance/)
npm run lint            # from package.json "scripts" (eslint)
npm run test-cov        # from package.json "scripts" (nyc, HTML coverage report)
node examples/<name>    # from Readme.md "Examples", e.g. node examples/hello-world
```

Node.js **≥ 18** (`package.json` `engines`). CI runs the suite on Node 18 through 26 (`.github/workflows/ci.yml`), so avoid syntax or APIs newer than Node 18. Tests run with `NODE_ENV=test` and deprecation warnings silenced (`test/support/env.js`). No services, databases or env vars are needed.

## Hot spots & landmines

**Where change happens** (most-edited by humans in the last 12 months):
- `lib/response.js`: 9 changes. Header and edge-case fixes (Content-Length vs Transfer-Encoding, 205/304 handling).
- `lib/request.js`: 5 changes.
- `package.json`: 13 changes, mostly dependency bumps for security fixes.

**Where it bites:**
- **Routing isn't here.** Path matching, `req.params` and the `next()` chain live in the `router` package (and `path-to-regexp` under it). Bugs that look like "Express routing" usually need a PR over there.
- `lib/response.js:126` (`res.send`): about 100 lines of branching on body type, status code and HTTP method, which every response goes through. Changes here reach every user, so add a test in `test/res.send.js` for each branch you touch.
- **Prototype swapping** (`lib/application.js:169`): `req`/`res` helpers come from prototypes, and sub-apps re-parent them on mount (`lib/application.js:109`). Adding a property to `req` the "obvious" way may not reach mounted apps.
- **Settings have side effects.** `app.set('etag' | 'query parser' | 'trust proxy', …)` also compiles a hidden `… fn` setting (`lib/application.js:365`). Read `lib/utils.js` before changing one.
- Tiny API surface, huge install base. Behavior changes are breaking changes, so check `History.md` for how past ones were announced.

## Words you'll hear

| Term | Means |
|---|---|
| middleware | a `(req, res, next)` function the router runs in order. Call `next()` to continue |
| route | a path plus per-method handlers, created by `app.route()` / `app.get()` |
| mount / sub-app | an Express app passed to `app.use('/path', subApp)`. It inherits settings and prototypes (`lib/application.js:109`) |
| setting | a key in `app.settings` set with `app.set` (e.g. `'trust proxy'`, `'etag'`, `'views'`) |
| final handler | the `finalhandler` package that sends 404s and error pages when nothing else responded |
| fresh / stale | whether the client's cached copy is still valid (`lib/request.js:469`), which decides 304 responses |
| trust proxy | how much to believe `X-Forwarded-*` headers for `req.ip`, `req.protocol`, `req.hostname` |

## Who knows what

| Area | Ask |
|---|---|
| `lib/` | Jon Church, Blake Embrey, Wes Todd, Sebastian Beltran |
| `test/` | Wes Todd, Jon Church, Blake Embrey, Chris de Almeida |
| dependency & security bumps | Dave Tashner, Sebastian Beltran |

No CODEOWNERS file. Names are from `git log` over the last 3 years, bots excluded. The bus factor is healthy at 17, though activity is low: about 50 human commits a year.

## Your first PR

1. **Add acceptance tests for untested examples.** Seven apps in `examples/` have no test in `test/acceptance/`: `online`, `route-middleware`, `search`, `session`, `static-files`, `view-constructor`, `view-locals`. Copy the pattern from `test/acceptance/hello-world.js`.
2. **Tighten a `res.send` edge case.** Read `lib/response.js:126-222` next to `test/res.send.js` and add tests for any branch (204/205/304, HEAD, Buffer bodies) you can't find a test for.
3. **Document a setting.** Pick one of `app.set`'s special settings (`lib/application.js:351`) and make sure its behavior is shown in an example or test.

## Open questions

- Where is the contributor guide? The README links to `expressjs/.github/CONTRIBUTING.md`, which lives in a different repo.
- Is a `History.md` entry required for every PR, or added by maintainers at release time?
- What's the policy for changes that require a matching release of `router`?
