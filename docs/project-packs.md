# Project Packs

Project packs are optional, compact technology guides in `project-packs/`. `init-project` suggests packs whose markers it detects; agents read a pack when working in a matching repository. Packs never install anything, and repository scripts, docs, and `AGENTS.md` always take precedence over pack suggestions.

Each technology pack uses the same sections: **Detect**, **Commands**, **Review focus**, **Release/verify**, and **Docs**. Version-sensitive API lookups go through the `live-docs` workflow using versions resolved from the project's lockfile.

## Languages and runtimes

| Pack | Path | Focus |
| --- | --- | --- |
| JavaScript | `project-packs/javascript/` | Browser vs Node.js vs edge runtimes, modules, async behavior, and package scripts. |
| TypeScript | `project-packs/typescript/` | Compiler configuration, module resolution, type checks, and declaration compatibility. |
| Node.js | `project-packs/nodejs/` | Node.js runtime/version, ESM/CommonJS, server lifecycle, and process/resource checks. |
| Python | `project-packs/python/` | Python/runtime and dependency lock, packaging, typing, tests, and async/resource checks. |
| PHP | `project-packs/php/` | PHP runtime, Composer, autoloading, static analysis, and test tooling. |
| Go | `project-packs/go/` | Go toolchain, tests/race checks, context cancellation, and service smoke. |
| Rust | `project-packs/rust/` | Rust toolchain/Cargo, formatting, Clippy, tests, features, and unsafe boundaries. |
| .NET | `project-packs/dotnet/` | .NET SDK/target frameworks, ASP.NET Core auth, EF Core, async, and publish checks. |

## Frontend frameworks

| Pack | Path | Focus |
| --- | --- | --- |
| Angular | `project-packs/angular/` | Angular architecture, signals, SSR, CLI/build output, and browser routes. |
| React + Vite | `project-packs/react-vite/` | React UI behavior, Vite build/configuration, browser smoke, and exposed env values. |
| Next.js | `project-packs/nextjs/` | Next.js routing, server/client boundaries, caching, and runtime smoke. |
| Vue / Nuxt | `project-packs/vue-nuxt/` | Vue reactivity, Nuxt rendering modes, server routes, and runtime config exposure. |
| SvelteKit | `project-packs/svelte-kit/` | SvelteKit load/actions, private vs public env, adapters, and runes. |
| Flutter | `project-packs/flutter/` | Flutter/Dart SDK pins, analyze/test, platform config, and store release proof. |

## Backend frameworks

| Pack | Path | Focus |
| --- | --- | --- |
| NestJS | `project-packs/nestjs/` | NestJS transports, guards, validation, migrations, and health checks. |
| FastAPI | `project-packs/fastapi/` | FastAPI/Pydantic contracts, async boundaries, lifespan, and ASGI smoke. |
| Django | `project-packs/django/` | Django ORM, migrations, permissions, settings hardening, and `check --deploy`. |
| Laravel | `project-packs/laravel/` | Laravel routes, middleware, Eloquent, migrations, queues, and endpoint smoke. |
| Ruby on Rails | `project-packs/rails/` | Rails strong params, authorization, migrations, jobs, and Brakeman/RuboCop. |
| Spring Boot | `project-packs/spring-boot/` | Spring Security, JPA/transactions, Actuator exposure, and Maven/Gradle wrappers. |

## Infrastructure

| Pack | Path | Focus |
| --- | --- | --- |
| Terraform | `project-packs/terraform/` | Terraform/OpenTofu fmt/validate, plan review, state and secret safety, apply proof. |

## Workflow and example packs

| Pack | Path | Focus |
| --- | --- | --- |
| Live Docs | `project-packs/live-docs/` | Optional version-compatible documentation lookup with Context MCP or official sources. |
| MCP | `project-packs/mcp/` | MCP integration guidance. |
| PulsAI profile | `project-packs/pulsai-profile/` | Optional example project profile, not generic ShipFrame behavior. |

## Adding a pack

Create `project-packs/<name>/README.md` with the five sections above, add a detection marker to `skills/init-project/SKILL.md`, list it here, and add it to `tests/test-project-packs.sh`.
