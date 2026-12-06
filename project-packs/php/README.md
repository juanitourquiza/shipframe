# PHP Technology Pack

Optional framework-agnostic ShipFrame guidance for PHP applications and libraries. Add a framework pack (such as Laravel) only when the project uses it; repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `composer.json` (`require.php`, `config.platform.php`, `autoload`, `scripts`) and `composer.lock` for exact versions.
- Runtime version from Docker/CI images, `.php-version`, or hosting config; required extensions (`ext-*`).
- Tooling config: `phpunit.xml(.dist)`, `pest` in dev deps, `phpstan.neon(.dist)`, `psalm.xml`, `.php-cs-fixer.php`, `pint.json`, `rector.php`.

## Commands

- Prefer `composer` scripts and CI-defined commands; otherwise run tools from `vendor/bin/` that are actually installed.
- `composer validate` and `composer install` with the lockfile; don't run `composer update` unless the task is a dependency upgrade.

## Review focus

- SQL via prepared statements (PDO/ORM bindings); no string-built queries.
- Output escaping in templates; `unserialize` on untrusted data, `eval`, `include` with user paths.
- File uploads: type/size validation and storage outside the web root.
- Password hashing via `password_hash`; random values via `random_bytes`/`random_int`.
- Strict types, type declarations, and compatibility across supported PHP versions.
- Secrets kept out of Composer config, committed `.env`, and logs.

## Release/verify

- Local proof: tests, static analysis, and formatter checks pass; `composer validate` is clean.
- Deployed proof: correct PHP version and extensions in the target, OPcache reset/deploy step done, affected endpoints respond.
- Report local and deployed evidence separately.

## Docs

- https://www.php.net/manual/en/ and migration guides at https://www.php.net/manual/en/appendices.php
- https://getcomposer.org/doc/
- Use `live-docs` with versions from `composer.lock`.
