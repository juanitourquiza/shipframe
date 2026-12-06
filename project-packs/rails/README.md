# Ruby on Rails Project Pack

Optional ShipFrame guidance for Ruby on Rails applications. Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `Gemfile` with `rails`, `Gemfile.lock` (exact versions), `config/application.rb`, `bin/rails`, `config/routes.rb`.
- Ruby version from `.ruby-version`, `Gemfile` `ruby` directive, `.tool-versions`, or Docker/CI images.
- Front-end and jobs: importmap/jsbundling/Propshaft/Sprockets, Hotwire (Turbo/Stimulus), Active Job backend (Solid Queue, Sidekiq, GoodJob).

## Commands

- Prefer `bin/` binstubs and CI-defined steps (`bin/rails test`, `bin/rspec`, `bin/rubocop`, `bin/brakeman`) that exist in the repo.
- Use `bundle exec` for gems without binstubs; check `bin/setup` and `bin/ci` if present.
- Avoid `db:reset`/`db:drop` on shared databases; use `db:migrate:status` and a disposable test DB.

## Review focus

- Strong parameters (`params.expect`/`permit`) on all mass assignment; authorization (Pundit, CanCanCan, or custom) on every action.
- SQL: `where` with bindings, no interpolated strings in `where`/`order`/`find_by_sql`.
- Views: `html_safe`/`raw` only with trusted content; CSRF protection active.
- Migrations: reversible, safe for production volume (indexes concurrently, backfills separate).
- N+1 queries (`includes`), callbacks with hidden side effects, and job idempotency.
- Credentials in `config/credentials*.yml.enc`; master keys never committed.

## Release/verify

- Local proof: test suite, RuboCop, Brakeman (if configured), and `db:migrate` on a fresh test DB.
- Deployed proof: migrations ran, assets precompiled, job workers running, health endpoint (`/up` in recent versions) and affected pages respond.
- Report local and deployed evidence separately.

## Docs

- https://guides.rubyonrails.org (versioned: `https://guides.rubyonrails.org/v7.2/`) and https://api.rubyonrails.org
- Security guide: https://guides.rubyonrails.org/security.html
- Use `live-docs` with versions from `Gemfile.lock`.
