# JavaScript Technology Pack

Optional ShipFrame guidance for JavaScript projects across browser, Node.js, and edge runtimes. Add a framework pack when one applies; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `package.json` (`type`, `exports`, `main`, `module`, `engines`, `scripts`) and the lockfile (`package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `bun.lock`/`bun.lockb`).
- Runtime target: browser bundles (bundler config), Node.js (`engines.node`, `.nvmrc`), edge/workers (`wrangler.toml`, edge runtime config), or several.
- Monorepo markers: `pnpm-workspace.yaml`, `workspaces` in `package.json`, `turbo.json`, `nx.json`.

## Commands

- Read `package.json` scripts and CI workflows; run them through the package manager implied by the lockfile.
- Only run lint/format/test/build scripts that exist; type checks apply only when `tsconfig.json`/`jsconfig.json` with `checkJs` is configured.
- In monorepos, use the workspace filter the repo uses (`pnpm --filter`, `npm -w`, `turbo run`).

## Review focus

- ESM vs CommonJS boundaries, `exports` map correctness, and default vs named import interop.
- Unhandled promise rejections, missing `await`, and error paths in async code.
- Untrusted input: XSS via `innerHTML`/template injection, prototype pollution, `eval`/`new Function`, ReDoS-prone regexes.
- Browser vs server globals (`window`, `process`, `Buffer`) used in the wrong runtime.
- Secrets in client bundles, source maps, or public env prefixes.
- Dependency changes: lockfile updated consistently, `npm audit`/equivalent advisories for added packages.

## Release/verify

- Local proof: lint, tests, and build pass using the lockfile-pinned package manager.
- Deployed proof: the real entry point runs (page loads with no console errors, CLI/server starts) in the target runtime.
- Keep local build proof separate from deployed proof.

## Docs

- https://developer.mozilla.org/en-US/docs/Web/JavaScript and https://tc39.es/ecma262/
- https://nodejs.org/docs/latest/api/ (pick the matching major) and the package manager's docs
- Use `live-docs` with versions resolved from the lockfile.
