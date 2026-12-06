# Go Project Pack

Optional ShipFrame guidance for Go modules, services, and CLIs. Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `go.mod` (module path, `go` directive, `toolchain` line), `go.sum`, and `go.work` for multi-module workspaces.
- Entry points under `cmd/`, `main` packages, generated code (`//go:generate`, protobuf, sqlc, mocks).
- Frameworks/libraries from `go.mod`: `net/http` routers (chi, gin, echo, fiber), gRPC, database drivers, migration tools.

## Commands

- Look for `Makefile`, `Taskfile.yml`, `magefile.go`, `justfile`, scripts, and CI workflows first.
- Common baselines when the repo has no wrapper: `go build ./...`, `go vet ./...`, `go test ./...`; add `-race` when concurrency changes.
- Use the configured linter (`.golangci.yml` → golangci-lint) and formatter (`gofmt`/`goimports`); regenerate code only with the repo's generator command.

## Review focus

- `context.Context` propagation and cancellation; no goroutine leaks or unbounded goroutines.
- Error handling: wrapped errors (`%w`), `errors.Is/As`, no swallowed errors, `defer Close()` on resources.
- Data races on shared maps/slices; mutex or channel ownership is clear.
- HTTP servers: timeouts (`ReadHeaderTimeout` etc.), request body limits, graceful shutdown.
- SQL built with placeholders, never string concatenation; `os/exec` arguments not shell-interpolated.
- Public API compatibility for exported identifiers and module major versions (`/v2` paths).
- `govulncheck` findings for affected dependencies.

## Release/verify

- Local proof: build, vet, lint, tests (with `-race` when relevant), and generated code unchanged after regeneration.
- Deployed proof: binary/image version, health endpoint, changed routes/RPCs, and logs from the target environment.
- Report local test results separately from deployed dependency/provider evidence.

## Docs

- https://go.dev/doc and https://pkg.go.dev/std (standard library)
- https://go.dev/doc/devel/release (release history) and https://pkg.go.dev for module docs at the locked version
- Use `live-docs` with versions from `go.mod`/`go.sum`.
