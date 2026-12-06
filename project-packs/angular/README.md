# Angular Project Pack

Optional ShipFrame guidance for Angular applications and libraries. Repository scripts, docs, and `AGENTS.md` take precedence over this pack.

## Detect

- `angular.json` (or `workspace.json`/`project.json` in Nx) and `@angular/core` in `package.json`.
- Resolve `@angular/core`, `@angular/cli`, and `typescript` from the lockfile; Angular pins a supported TypeScript range per major.
- Note standalone vs NgModule bootstrapping, SSR (`@angular/ssr`, `server.ts`), zoneless change detection, and the builder (`@angular/build:application` vs legacy webpack builders).

## Commands

- Read `package.json` scripts and `angular.json` targets (`build`, `test`, `lint`, `serve`, `e2e`) before running anything; `ng lint`/`ng e2e` only exist when a builder is configured.
- Prefer the repo's package-manager wrapper (`npm run build`, `pnpm build`) over a global `ng`.
- Identify the unit-test runner from config (Karma/Jasmine, Jest, Vitest, Web Test Runner); don't assume one.

## Review focus

- Signals, `computed`/`effect` misuse, `OnPush` change detection, and subscription cleanup (`takeUntilDestroyed`, `async` pipe).
- Template security: avoid `bypassSecurityTrust*` and `innerHTML` with untrusted input; keep Angular's sanitization in place.
- Routing guards/resolvers as UX only; enforce authorization on the server.
- SSR/hydration: browser-only APIs (`window`, `localStorage`) behind platform checks or `afterNextRender`.
- `environment*.ts` and build-time config ship to the browser; never place secrets there.
- Bundle budgets in `angular.json`, lazy-loaded routes, and `@defer` blocks when affecting size.

## Release/verify

- Local proof: lint, typecheck (part of `ng build`), unit tests, and a production build without budget errors.
- Deployed proof: smoke changed routes (including deep links/refresh with the server's fallback config), assets under the correct `baseHref`, and SSR output if used.
- Report local build evidence separately from deployed-environment evidence.

## Docs

- https://angular.dev (current) and https://angular.dev/reference/versions (version compatibility)
- https://angular.dev/update-guide for major-version migrations
- Use `live-docs` with the locked `@angular/core` version.
