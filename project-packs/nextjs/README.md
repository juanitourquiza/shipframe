# Next.js Project Pack

Optional ShipFrame guidance for Next.js applications. Combine with the React/TypeScript packs as needed; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `next` in `package.json` and `next.config.{js,mjs,ts}`; resolve `next` and `react` from the lockfile.
- Router: `app/` (App Router) vs `pages/` (Pages Router), or both; `src/` prefix possible.
- Runtime/deploy target: Node.js server, `output: 'standalone'`/`'export'`, edge runtime routes, or a hosting adapter. Do not assume Vercel.
- Request interception file: `middleware.ts` or `proxy.ts` (newer majors rename middleware to proxy).

## Commands

- Read `package.json` scripts and CI; typical `dev`, `build`, `start`, `lint`, `test`, but run only defined scripts.
- `next build` performs type checking and linting depending on version/config; still run repo-defined lint and typecheck separately when configured.
- Use the package manager implied by the lockfile.

## Review focus

- Server/client boundaries: `"use client"` placement, no server-only modules or secrets imported into client components (`server-only` package helps).
- Server Actions and Route Handlers validate input and authorize the caller; they are public endpoints.
- `NEXT_PUBLIC_*` variables are inlined into client bundles.
- Caching and revalidation semantics differ by major version (`fetch` cache defaults, `revalidatePath`/`revalidateTag`, `dynamic`); check the locked version's behavior.
- Middleware/proxy matchers, redirects, and auth checks don't replace authorization in handlers.
- Metadata, `next/image` remote patterns, and headers (CSP, security headers) when affected.

## Release/verify

- Local proof: lint, typecheck, tests, and a production `build` with no errors; inspect the route summary for unexpected dynamic/static changes.
- Deployed proof: smoke affected routes (SSR, static, API), auth flows, and revalidation in the intended runtime.
- Separate local build proof from deployed proof.

## Docs

- https://nextjs.org/docs (App and Pages Router sections) and upgrade guides at https://nextjs.org/docs/app/guides/upgrading
- https://react.dev for React APIs
- Use `live-docs` with the locked `next` version.
