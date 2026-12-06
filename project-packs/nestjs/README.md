# NestJS Project Pack

Optional ShipFrame guidance for NestJS services. Combine with the Node.js and TypeScript packs; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `@nestjs/core` and `@nestjs/common` in `package.json`, `nest-cli.json`, and `main.ts` bootstrap (`NestFactory.create`/`createMicroservice`).
- Transport: HTTP adapter (Express or Fastify), GraphQL (`@nestjs/graphql`), microservices, WebSockets.
- ORM/migrations (TypeORM, Prisma, MikroORM, Mongoose), queues (`@nestjs/bullmq`), schedulers (`@nestjs/schedule`).

## Commands

- Read `package.json` scripts and CI; typical scripts are `build`, `lint`, `test`, `test:e2e`, but run only those defined.
- Use the package manager implied by the lockfile; run migrations only against a disposable or approved database.

## Review focus

- Global `ValidationPipe` with `whitelist`/`forbidNonWhitelisted` and DTO validation via class-validator or schema validators.
- Guards on every protected controller/resolver; check `@Public()`-style bypass decorators and role metadata.
- Provider scopes (`REQUEST` scope cascades and costs), circular dependencies (`forwardRef`), and module exports.
- Exception filters map errors without leaking internals; interceptors don't swallow errors.
- Serialization (`ClassSerializerInterceptor`, `@Exclude`) to avoid returning secrets or password hashes.
- Graceful shutdown (`enableShutdownHooks`) and resource cleanup in `onModuleDestroy`.
- OpenAPI (`@nestjs/swagger`) changes treated as contract changes.

## Release/verify

- Local proof: lint, typecheck/build, unit and e2e tests (e2e often needs a test DB), migration generation diff is clean.
- Deployed proof: health/readiness endpoint (e.g. `@nestjs/terminus`), changed routes/messages on the intended transport, worker/queue consumers running.
- Do not assume databases or providers are reachable from local tests; report live integration proof separately.

## Docs

- https://docs.nestjs.com and migration guide at https://docs.nestjs.com/migration-guide
- Underlying adapter docs (Express or Fastify) for request-level behavior
- Use `live-docs` with the locked `@nestjs/core` version.
