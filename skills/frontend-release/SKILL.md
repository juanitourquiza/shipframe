---
name: frontend-release
description: Verify frontend releases with project-aware build, route smoke checks, assets, i18n, and version validation.
allowed-tools: Read Glob Grep Bash
argument-hint: '[--app <name>] [--environment <name>]'
effort: medium
---

# Frontend Release

Use for Angular, React, Vue, Svelte, static, or SPA frontend releases.

## Steps

1. Load `project-profile` for app-specific release rules.
2. Detect framework and package manager from repo files.
3. Identify build output policy: committed artifact, CI artifact, or platform build.
4. Run or list exact checks: install status, lint, typecheck, tests, build.
5. Inspect generated entrypoints and lazy chunks where relevant.
6. Smoke public routes and app routes required by the profile.
7. Capture visual evidence for every screen the change touched (see below).
8. Run `deploy-evidence` before declaring completion.

## Visual evidence

Passing tests do not prove the layout survived. When the change alters
visible UI:

1. List the screens or routes the diff touches.
2. With browser tooling (for example the Playwright MCP server's
   `browser_resize` and `browser_take_screenshot`), open each screen in the
   target environment and capture it at mobile width (375×812) and desktop
   width (1280×800), plus any breakpoint the project profile names.
   Capture only the touched screens and prefer screenshots over repeated
   accessibility snapshots, which cost far more tokens.
3. Look at each capture before attaching it: overflow, overlapping or clipped
   text, missing assets, broken navigation, and untranslated strings.
4. Attach the captures (or their paths) to the release evidence and the PR,
   labeled with route, width, and environment.
5. Use synthetic data and never capture secrets, tokens, or personal data.

If no browser tooling is available, do not retry: say so in the evidence and
list the screens a human must check at both widths; do not claim visual
verification.

## Required checks to consider

- Version or build identifier where the project has one.
- i18n files when visible text changes.
- Critical routes and auth redirects.
- Console/network errors for browser apps when browser tooling is available.
- Static asset paths and cache-sensitive files.

Never mark complete without exact environment smoke evidence.
