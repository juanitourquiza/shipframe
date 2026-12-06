# Node.js Runtime Pack

Optional runtime-focused ShipFrame guidance for Node.js services, CLIs, and tooling. Use framework packs (NestJS, Next.js) for framework checks; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- Runtime target from `engines.node`, `.nvmrc`/`.node-version`/`.tool-versions`, `volta` config, CI matrices, Dockerfiles, and hosting config; report conflicts instead of guessing.
- Module mode from `package.json` `type` and file extensions (`.mjs`/`.cjs`); entry points from `bin`, `main`, `exports`, or start scripts.
- Package manager from the lockfile and `packageManager` field (Corepack).

## Commands

- Read `package.json` scripts and CI workflows; run defined lint, typecheck, test, and build scripts only.
- Test runner may be `node --test`, Jest, Vitest, Mocha, or other; determine it from config.

## Review focus

- Async error handling: unhandled rejections, missing `await`, error-first callbacks mixed with promises.
- Graceful shutdown on `SIGTERM`/`SIGINT`: stop accepting connections, drain, close pools.
- Streams with backpressure and `pipeline()`; no unbounded buffering of request bodies.
- `child_process` with argument arrays, not shell strings built from input; path traversal on file APIs.
- Event-loop blocking (sync crypto/fs, heavy JSON) in request paths.
- Supported-runtime APIs: avoid features newer than the lowest supported Node major.
- Dependency advisories for added or upgraded packages.

## Release/verify

- Local proof: lint, tests, and build pass on the supported Node version(s).
- Deployed proof: the actual CLI/server entry point starts on the target runtime, health checks pass, and logs show no startup errors.
- Report local and deployed evidence separately.

## Docs

- https://nodejs.org/docs/latest/api/ (switch to the matching major, e.g. `/docs/latest-v22.x/api/`)
- https://nodejs.org/en/about/previous-releases for release/LTS status
- Use `live-docs` for version-matched Node.js or package APIs.
