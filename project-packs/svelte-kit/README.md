# SvelteKit Project Pack

Optional ShipFrame guidance for SvelteKit applications (and plain Svelte components). Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `@sveltejs/kit` and `svelte` in `package.json`, `svelte.config.js`, `src/routes/`; adapter package (`@sveltejs/adapter-*`) defines the deploy target.
- Resolve `svelte` (Svelte 4 vs 5 runes syntax differs) and `@sveltejs/kit` versions from the lockfile.
- Rendering: `prerender`, `ssr`, `csr` page options and `+page`/`+layout`/`+server` file conventions.

## Commands

- Read `package.json` scripts and CI; typical `dev`, `build`, `preview`, `check` (svelte-check), `lint`, `test`, but run only defined ones.
- `svelte-check` is the type/diagnostic step; `vite build` alone does not type-check.

## Review focus

- `+page.server.ts`/`+server.ts` load functions and form actions validate input and authorize; they are public endpoints.
- Server-only code in `$lib/server` and `$env/static/private`/`$env/dynamic/private`; `$env/*/public` and `PUBLIC_*` reach the browser.
- `{@html}` only with sanitized content.
- Hooks (`hooks.server.ts`) auth handling, cookie options, and CSRF origin checks not disabled.
- Svelte 5 runes (`$state`, `$derived`, `$effect`) misuse; effects used for derived state.
- Universal `load` runs on both server and client; no secrets there.

## Release/verify

- Local proof: `check`, lint, tests, and production build succeed; `preview` smoke of changed routes.
- Deployed proof: routes, form actions, and endpoints work on the configured adapter's platform; prerendered pages reflect the change.
- Report local and deployed evidence separately.

## Docs

- https://svelte.dev/docs/kit and https://svelte.dev/docs/svelte
- Adapter docs: https://svelte.dev/docs/kit/adapters
- Use `live-docs` with the locked `@sveltejs/kit`/`svelte` versions.
