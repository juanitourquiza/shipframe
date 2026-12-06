# TypeScript Technology Pack

Optional ShipFrame guidance for TypeScript libraries and applications. Add runtime/framework packs as needed; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `tsconfig*.json` (including `extends` chains and project `references`) and `typescript` in the lockfile.
- Compiler/transpiler path: `tsc`, `tsc -b`, SWC, esbuild, Babel, `tsx`/`ts-node`, or native type stripping in the runtime.
- Library output: `declaration`, `exports`/`types` fields in `package.json`, dual ESM/CJS builds.

## Commands

- Read `package.json` scripts and CI; type checking is often a separate `typecheck` script (`tsc --noEmit`) from build.
- Transpile-only builds (SWC/esbuild/Vite) do not catch type errors; run the repo's typecheck separately.
- Run tests separately: passing type checks do not replace runtime tests.

## Review focus

- `strict` flags, `any`/`as` casts, and non-null assertions hiding real bugs; prefer `unknown` + narrowing at boundaries.
- Runtime validation for external data (API responses, env, user input); types alone don't validate.
- `module`/`moduleResolution` (`NodeNext`, `Bundler`) consistent with the runtime and package `exports`.
- `target`/`lib` match supported runtimes; path aliases resolved at runtime and in tests.
- Exported types are public API: breaking changes in declarations, generics, or overloads.
- `@ts-ignore`/`@ts-expect-error` additions justified.

## Release/verify

- Local proof: typecheck, lint, tests, and build pass; for libraries, inspect emitted `.d.ts` and `exports` (e.g. pack a tarball).
- Deployed/published proof: consumers or the running app use the new build; report separately from local proof.

## Docs

- https://www.typescriptlang.org/docs/ and https://www.typescriptlang.org/tsconfig/
- Release notes: https://www.typescriptlang.org/docs/handbook/release-notes/overview.html
- Use `live-docs` for version-sensitive framework APIs, based on the resolved dependency version.
