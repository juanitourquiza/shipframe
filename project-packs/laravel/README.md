# Laravel Project Pack

Optional ShipFrame guidance for Laravel web and API projects. Combine with the PHP pack; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `artisan`, `bootstrap/app.php`, and `laravel/framework` in `composer.json`; resolve exact versions from `composer.lock`.
- PHP version from `composer.json` `require.php`, `config.platform`, Docker/CI images, or hosting config.
- Front-end tooling (Vite + `laravel-vite-plugin`, Inertia, Livewire), queue driver, and first-party packages (Sanctum, Passport, Horizon, Octane).

## Commands

- Read `composer.json` scripts, `package.json` scripts, `Makefile`, Sail/Docker config, and CI workflows.
- Tests via the repo's runner (`php artisan test`, `vendor/bin/phpunit`, `vendor/bin/pest`); static analysis (PHPStan/Larastan, Psalm) and formatter (Pint, PHP-CS-Fixer) only if configured.
- Avoid `migrate:fresh`, `db:wipe`, or cache clears on shared databases/environments without explicit approval.

## Review focus

- Mass assignment (`$fillable`/`$guarded`), validation via Form Requests, and authorization via policies/gates on every action.
- Raw queries (`DB::raw`, `whereRaw`) use bindings; N+1 queries are eager-loaded.
- Blade `{!! !!}` output only with trusted content; CSRF middleware intact for web routes.
- Migrations are reversible and safe for production data volume (locks, defaults, backfills).
- Queued jobs are idempotent and serializable; scheduled tasks and events reviewed when touched.
- `.env` changes documented with keys only; `config:cache` means `env()` must be read only inside config files.

## Release/verify

- Local proof: tests, static analysis, formatter check, `php artisan route:list`/`config:cache` succeed where relevant.
- Deployed proof: migrations ran, queues/workers restarted, health endpoint and affected routes respond in the target environment.
- Report local results separately from deployed evidence.

## Docs

- https://laravel.com/docs (select the locked major, e.g. `/docs/12.x`) and https://laravel.com/docs/upgrade
- https://laravel.com/api/ for API reference
- Use `live-docs` with the `laravel/framework` version from `composer.lock`.
