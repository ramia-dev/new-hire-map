# 🗺️ New hire map: gin

> Gin is a fast HTTP web framework for Go: a radix-tree router, a middleware chain and a `Context` object with helpers for binding requests and rendering responses.
> Generated 2026-12-12 at commit `eb4d4b5` by [new-hire-map](https://github.com/ramia-dev/new-hire-map). Facts are linked to files. Anything marked *(unverified)* is a best guess.

## Vitals

```
REPO VITALS · gin
─────────────────────────────────────────
Age          12 years · 2,024 commits
People       549 all time · 44 active this year
Bus factor   11  🟢
Stack        Go 1.26 · net/http · pluggable JSON codecs
Size         98 files · 24,258 lines
Tests        40 test files
Hot zone     context.go
Landmines    9 TODO/XXX (most are test data, see below)
Read time    ~10 min
```

## In one paragraph

`gin.Default()` returns an `*Engine`, which is a plain `http.Handler`. Routes are registered through `RouterGroup`, which joins the group's middleware with the route's handler into a single `HandlersChain` and stores it in a **per-HTTP-method radix tree** (`tree.go`). On each request the engine takes a `*Context` from a `sync.Pool`, looks up the path in the tree and runs the chain with `c.Next()`. Handlers read input through `binding/` (`ShouldBindJSON` and friends) and write output through `render/` (`c.JSON`, `c.HTML`…). After the request, the `Context` goes back to the pool for reuse.

## The big picture

```mermaid
flowchart LR
  NET[net/http server] --> SERVE["Engine.ServeHTTP  gin.go"]
  SERVE --> POOL["sync.Pool of *Context"]
  SERVE --> ROUTE["handleHTTPRequest  gin.go"]
  ROUTE --> TREE["radix tree  tree.go"]
  ROUTE --> NEXT["Context.Next  context.go"]
  NEXT --> MW["Logger / Recovery  logger.go recovery.go"]
  NEXT --> H[your handler]
  H --> BIND["binding/  request → struct"]
  H --> RENDER["render/  struct → response"]
  RENDER --> CODEC["codec/json  std / sonic / go_json / jsoniter"]
  GROUP["RouterGroup  routergroup.go"] -. registers .-> TREE
```

## Where things live

| Path | What's there | Touch it when… |
|---|---|---|
| `gin.go` | `Engine`: `New`/`Default`, settings, `ServeHTTP`, `Run*` variants | changing request entry, server startup or engine options |
| `context.go` | `Context`: params, query/form access, binding, rendering, abort/next, `Copy` | most feature work. It's the hottest and biggest file |
| `routergroup.go` | `GET`/`POST`/…, `Group`, `Use`, static file routes | changing route registration or groups |
| `tree.go` | the radix-tree router (insert + lookup, wildcards, case-insensitive paths) | routing bugs. Handle with care |
| `binding/` | request decoders (JSON, form, query, URI, header, XML, YAML, TOML, protobuf, msgpack) | "my struct didn't bind" bugs |
| `render/` | response encoders (JSON variants, HTML, XML, YAML, redirect, reader…) | output format bugs |
| `codec/json/` | the JSON implementation, chosen by build tag | JSON performance or compatibility |
| `logger.go`, `recovery.go` | the two default middlewares | logging format, panic handling |
| `ginS/` | a package-level singleton API (`ginS.GET(...)`) | rarely |
| `docs/doc.md` | the long-form user guide (2,700 lines) | every user-facing change |

## Follow one request

**`GET /ping` from the README example**

1. `README.md:74`: `gin.Default()` (`gin.go:250`) calls `New()` and adds `Logger()` and `Recovery()` with `engine.Use` (`gin.go:363`).
2. `README.md:77`: `r.GET("/ping", …)` goes to `RouterGroup.handle` (`routergroup.go:110`). It builds the absolute path, **copies** the group's middleware plus your handler into one chain (`combineHandlers`, `routergroup.go:277`), and inserts it into the GET tree (`gin.go:387` → `tree.go:135`).
3. `gin.go:691`: `net/http` calls `Engine.ServeHTTP`, which takes a `*Context` from the pool (line 696) and resets it.
4. `gin.go:719`: `handleHTTPRequest` picks the method's tree and calls `root.getValue` (line 744) to find the handler chain and path params.
5. `gin.go:751`: `c.Next()` (`context.go:197`) runs the chain by index: Logger → Recovery → your handler. Middleware calls `c.Next()` itself to run code before and after the rest of the chain.
6. `context.go:1259`: your handler's `c.JSON(200, gin.H{...})` calls `c.Render` (`context.go:1201`) with `render.JSON` (`render/json.go:57`), which encodes through `codec/json`.
7. `gin.go:752`: the status and headers are flushed with `WriteHeaderNow`, and `ServeHTTP` puts the `Context` back in the pool (line 703). If no route matched, the engine sends a 405 (when enabled) or a 404 instead.

## Run it

```bash
make test                          # from Makefile + .github/workflows/gin.yml (go test with coverage over gin, binding, render, ginS)
TESTTAGS="-tags nomsgpack" make test   # CI also runs with nomsgpack, sonic and go_json tags (gin.yml matrix)
make vet                           # from Makefile
make fmt-check                     # from Makefile
golangci-lint run                  # CI lint job uses golangci-lint v2.11 with .golangci.yml
go test -run TestContextCopy ./... # quick single test (standard Go, unverified for this repo's flags)
```

Go **1.26** (`go.mod`). CI tests Go 1.26 and 1.27 across OSes and **four JSON build-tag variants**, so code that touches JSON must work with all of them. No services or env vars are needed.

## Hot spots & landmines

**Where change happens** (most-edited by humans in the last 12 months):
- `context.go`: 16 changes (plus 15 to `context_test.go`). Most new features land here.
- `go.mod`: 10 changes (dependency bumps).
- `docs/doc.md`: 8 changes.
- `tree.go`, `routergroup.go`: 5 each.

**Where it bites:**
- **Pooled contexts.** `*Context` is reused across requests (`gin.go:696`/`703`). Keeping `c` after the handler returns, or using it in a goroutine, reads another request's data. Use `c.Copy()` (`context.go:122`) for goroutines.
- **Middleware order is frozen at registration.** Routes copy the group's handlers when they're registered (`routergroup.go:277`), so `Use()` called *after* `GET(...)` doesn't apply to that route.
- **`tree.go` is subtle.** About 950 lines of wildcard, catch-all and case-insensitive matching. Every change needs cases in `tree_test.go`. The 4 "XXX" markers found are test strings like `/PREFIX/XXX`, not warnings.
- **Build tags change behavior.** `codec/json/` has four implementations selected by `-tags` (e.g. `sonic.go` builds only with `sonic` on Linux, Windows or macOS). A JSON fix may need to go into more than one file.
- **`make lint` is outdated.** It installs `golint`, but CI uses `golangci-lint` and `.golangci.yml`. Run the latter.
- **Big files:** `context.go` (1,543 lines), `tree.go` (957) and `gin.go` (861).

## Words you'll hear

| Term | Means |
|---|---|
| `HandlerFunc` / `HandlersChain` | `func(*gin.Context)`, and the ordered list of them run for a route |
| middleware | a handler that calls `c.Next()` to run the rest of the chain, or `c.Abort()` to stop it (`context.go:216`) |
| `RouterGroup` | a path prefix plus shared middleware. `Engine` embeds the root group |
| radix tree | the prefix tree in `tree.go` that maps paths (with `:param` and `*catchAll`) to handlers |
| binding | decoding the request (body, query, URI, headers) into a struct, with validation |
| render | a type that knows how to write one response format (`render/render.go`) |
| `gin.H` | shorthand for `map[string]any` |
| mode | `debug` / `release` / `test`, which controls debug printing (`mode.go`) |

## Who knows what

| Area | Ask |
|---|---|
| core (`gin.go`, `context.go`, `tree.go`) | Bo-Yi Wu, Flc゛ |
| `binding/` | takanuva15, Matthieu MOREL |
| `render/` | Matthieu MOREL, Flc゛ |

No CODEOWNERS file. Names are from `git log` over the last 3 years, bots excluded. Bo-Yi Wu is the most active maintainer (18% of human commits this year). The bus factor of 11 shows a broad contributor base.

## Your first PR

1. **Write the pool-reuse test the code asks for.** `context_test.go:48` lists "test that information is not leaked when reusing Contexts (using the Pool)", and no test for it exists yet. Send two requests through one engine and assert that nothing (keys, params, errors) carries over.
2. **Clean up the stale TODO list.** The other items at `context_test.go:44-47` are already covered (`TestContextFile` at line 81, and 8 `c.Negotiate` tests). Remove them along with the bare `// TODO` at line 1767, or turn them into real tests.
3. **Fix `make lint`.** Point it at `golangci-lint` so it matches CI (`.github/workflows/gin.yml`).

## Open questions

- Is `ginS/` still maintained, or kept only for compatibility?
- Which JSON codec do maintainers treat as the reference when behavior differs?
- Is `docs/doc.md` the source for the website docs, or a separate copy?
