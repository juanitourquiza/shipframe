# Project profiles

ShipFrame keeps project-specific behavior out of the generic core.

A project can opt in with:

```text
shipframe.profile.md
.shipframe/profile.md
.shipframe/project-profile.md
```

Create a starter with `npx shipframe init` (`--dry-run` to preview). It looks at
the project root and two folder levels below it, then writes
`.shipframe/profile.md` with the detected stack, the lint/test/build scripts
found in the root `package.json`, and the review and release guidance of the
matching technology packs. It runs locally, makes no network calls, and never
changes an existing profile. Replace its TODO lines with your team's rules.

Profiles can define:

- repo topology;
- release/deploy process;
- smoke-test routes;
- version/tag policy;
- i18n rules;
- client copy constraints;
- integration-specific verification.

Technology and project packs live in `project-packs/`:

- `project-packs/live-docs/` — optional version-compatible documentation lookup with Neuledge or official sources.
- Language/runtime packs: `javascript/`, `typescript/`, `php/`, `nodejs/`, `python/`, `rust/`, and `go/`.
- Framework/build packs: `angular/`, `laravel/`, `react-vite/`, `nextjs/`, `nestjs/`, and `fastapi/`.
- `project-packs/mcp/` — MCP integration guidance.
- `project-packs/pulsai-profile/` — optional example profile, not generic ShipFrame behavior.

`init-project` suggests relevant packs after detecting a project's stack; it does
not copy a pack, install Context, download docs, or edit a host's MCP config.
Context is the optional documentation provider used by `live-docs`, not a pack
for any one framework. For API-dependent changes, resolve the dependency version
from the lockfile and consult matching docs through Context when connected, or
official versioned docs otherwise.

The PULSAI profile is intentionally optional: it is useful for PULSAI-style projects but not hardcoded into the public ShipFrame workflow.

---

[← Back to README](../README.md)
