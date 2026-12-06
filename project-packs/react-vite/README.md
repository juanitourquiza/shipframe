# React and Vite Project Pack

Optional ShipFrame guidance for React single-page apps built with Vite. Use the Next.js pack for Next.js; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `vite.config.{ts,js,mjs}` with `@vitejs/plugin-react` or `@vitejs/plugin-react-swc`, and `react`/`react-dom` in `package.json`.
- Resolve `react`, `vite`, plugins, and router (`react-router`, TanStack Router) from the lockfile.
- Note `base` path, aliases, env prefix, build target, and any SSR/prerender setup.

## Commands

- Read `package.json` scripts and CI; typical `dev`, `build`, `preview`, `lint`, `test`, `typecheck`, but run only defined ones.
- `vite build` does not type-check; run `tsc --noEmit`/`tsc -b` when the repo has a typecheck script.
- Test runner is often Vitest with Testing Library; Playwright/Cypress for e2e if configured.

## Review focus

- Effects: dependency arrays, cleanup, race conditions in data fetching, unnecessary effects for derived state.
- Keys in lists, stable identities, and state colocation; avoid prop drilling regressions.
- `dangerouslySetInnerHTML` only with sanitized content; URL inputs validated (`javascript:` links).
- `import.meta.env` and `VITE_*` values are public client data; never put secrets there.
- Accessibility: semantic elements, labels, focus management on route changes.
- Client-side route guards are UX only; authorization lives on the API.

## Release/verify

- Local proof: typecheck, lint, tests, and `vite build` succeed; `vite preview` smoke of changed routes.
- Deployed proof: affected routes, deep links/refresh (SPA fallback), and assets load under the hosting `base` path with no console errors.
- Separate local build proof from deployed proof.

## Docs

- https://react.dev and https://vite.dev/guide/
- https://vite.dev/guide/env-and-mode for env exposure rules
- Use `live-docs` for version-matched React/Vite APIs, and official docs if Context has no compatible package.
