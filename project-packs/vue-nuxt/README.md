# Vue and Nuxt Project Pack

Optional ShipFrame guidance for Vue applications and Nuxt projects. Combine with the TypeScript/JavaScript packs; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `vue` in `package.json`; Nuxt via `nuxt` dependency and `nuxt.config.{ts,js}`; plain Vue usually via `vite.config.*` with `@vitejs/plugin-vue`.
- Resolve `vue`, `nuxt`, `vue-router`, `pinia` from the lockfile; Vue 2 vs Vue 3 and Nuxt 2/3/4 differ substantially.
- Nuxt rendering mode (SSR, SSG via `nuxt generate`, SPA, hybrid `routeRules`) and Nitro deployment preset.

## Commands

- Read `package.json` scripts and CI; typical `dev`, `build`, `generate`, `preview`, `lint`, `test`, `typecheck`, but run only defined ones.
- Type checking uses `vue-tsc` (or `nuxi typecheck`); bundling alone does not type-check `.vue` files.
- Unit tests often Vitest + Vue Test Utils (`@nuxt/test-utils` for Nuxt); e2e via Playwright/Cypress if configured.

## Review focus

- `v-html` only with sanitized content; dynamic `href`/`src` bindings validated.
- Reactivity pitfalls: destructuring reactive objects, `ref` vs `reactive`, watchers without cleanup.
- Nuxt server routes (`server/api`) validate input and authorize; they are public endpoints.
- `runtimeConfig.public` and `VITE_*`/`NUXT_PUBLIC_*` values are exposed to clients; secrets stay in private runtime config.
- SSR/hydration: browser-only APIs inside `onMounted`/`<ClientOnly>`; `useFetch`/`useAsyncData` keys and caching.
- Route middleware is UX; enforce authorization on the server.

## Release/verify

- Local proof: lint, typecheck, tests, and production build/generate succeed; preview smoke of changed routes.
- Deployed proof: SSR/static routes, deep links, server API routes, and assets work in the target preset/host with no hydration errors.
- Report local and deployed evidence separately.

## Docs

- https://vuejs.org/guide/ and https://router.vuejs.org, https://pinia.vuejs.org
- https://nuxt.com/docs (versioned; check the locked major)
- Use `live-docs` with the locked `vue`/`nuxt` versions.
