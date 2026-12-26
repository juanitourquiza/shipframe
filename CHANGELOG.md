# Changelog

## Unreleased

### Fixed

- Release workflow: older post-release checklists are now closed when a new one opens. The search it used (`"Post-release v"`) never matched anything, because GitHub searches whole words.
- Release workflow: the Hermes catalog PR starts from the catalog's current `main` instead of the maintainer's fork, which could be far behind and produced a PR with conflicts. If the token is not allowed to do that, the job warns and falls back to the fork.

## v1.7.0 — 2026-12-26

ShipFrame installs on native Windows through npm again, and `shipframe init` gives a project its first profile.

### Added

- `shipframe init` detects a project's stack (21 technology packs, monorepos included) and writes a starter `.shipframe/profile.md` with its verification commands and the matching packs' review and release guidance. `--dry-run` previews it; an existing profile is never changed. Also available as `./install.sh init` and `shipframe install init` (Homebrew).
- The interactive installer menu offers the AGENTS.md target (Cursor, Gemini CLI, Copilot, …) and marks the agents it detects. "Exit" moved from 6 to 7.
- `--verbose` lists every skill during install, upgrade, and repair.
- Docs: installing with the open `skills` CLI (`npx skills add juanitourquiza/shipframe`).

### Changed

- Install output is a summary by default instead of one line per skill, and the banner and colors are left out of logs and pipes. `NO_COLOR` is honoured.
- Release: opening a post-release checklist issue now closes the older open checklists with a "Superseded by #N" comment, since each new checklist covers every platform for the newest version. The duplicate check no longer pipes into `grep -q` (shellcheck SC2337).
- `install.sh` no longer pipes into `grep -q` (shellcheck 0.12, SC2337), which also made CI fail. Under `pipefail` the GitHub SSH check could return false even when authentication worked, because `ssh -T git@github.com` exits 1 and `grep -q` can exit early.

### Fixed

- Native Windows: `package.json` listed only macOS and Linux in `os`, so npm and npx refused to install ShipFrame on Windows (`EBADPLATFORM`) although it has been supported since v1.4.0. The CLI test now installs the packed tarball with npm, on Windows too.
- `shipframe upgrade` refreshes every project installed with `--agents`; only the last one was recorded before. Re-run `shipframe install --agents` once in older projects to record them.
- `uninstall` now removes the target from the install state, so a later `upgrade` no longer reinstalls it, and it keeps the shared `~/.agents/skills` links while Codex or another `--agents` project still uses them.
- GitLab AI MR reviewer: the installer now stops with a clear message when the project's top-level `stages:` list leaves out `test`, the stage the review job runs in, instead of installing a job GitLab rejects with an unknown-stage error (#49). Default stages, and stage forms it cannot read safely (anchors, multiline lists), are left alone.

## v1.6.3 — 2026-12-08

### Changed

- Closing rule for UI work: a task that changes a screen is not done without a mobile (375 px) and a desktop (1280 px) capture of that screen. `implement-task` adds Step 7c (captures only when the diff touches components, pages, templates, styles or visible i18n; only the touched screens; screenshots instead of repeated accessibility snapshots; base URL from the project profile, `AGENTS.md`, or one question), saves them to `.github/evidence/`, and reports ⚠️ Partial with the screens a human must check when no browser or running app is available. `create-pr` links the captures per screen and width and keeps UI PRs without them as Draft; `deploy-evidence` cannot return Complete for UI releases without them; `implement-task-agent` returns the captures still pending when it has no browser tool. Suggested by a reader of the v1.6 launch post.

## v1.6.2 — 2026-12-08

### Changed

- `frontend-release` requires visual evidence when a change alters visible UI: a mobile (375 px) and a desktop (1280 px) capture of every touched screen, reviewed for layout breakage and attached to the release evidence and PR. Without browser tooling it lists the screens a human must check instead of claiming visual verification. Suggested by a reader of the v1.6 launch post.

### Fixed

- Release: the MCP Registry duplicate check asks for the exact version (the search endpoint does not match full names), and the Hermes catalog job closes its own older open bump PRs once the new one is open.

## v1.6.1 — 2026-12-07

### Added

- ShipFrame's MCP server is listed in the official MCP Registry as `io.github.juanitourquiza/shipframe` (`server.json`, `mcpName` in `package.json`). A new release job publishes each stable version through GitHub OIDC with a pinned, checksum-verified `mcp-publisher`; no extra secrets.
- `glama.json` so the Glama MCP directory can attribute the server to its maintainer.
- A Claude plugin directory build (`scripts/build-claude-directory-plugin.py`, branch `claude-directory`): the 44 skills and 11 agents without hooks, the local Playwright MCP server or `bin/`, which the directory accepts only from verified organizations. It also leaves out bundled scripts (the project-memory skills state the equivalent `git config` commands) trims `allowed-tools` to Read, Grep, Glob and LS, and writes agent frontmatter as one-line `key: value` entries (preloaded `skills` become an instruction in the agent body). The release workflow refreshes the branch on every stable tag.
- `PRIVACY.md` and `TERMS.md`: ShipFrame collects nothing; the only network calls are the opt-out npm version check, installs/upgrades, `shipframe star`, and the PR reviewer you configure. The website uses Google Analytics 4.

### Changed

- The ChatGPT/Codex plugin bundle no longer contains the Codex prompt hook (the OpenAI plugin directory rejects hooks; `shipframe install --codex` still installs it) and declares support, privacy-policy and terms URLs.
- The release job that bumps the Hermes plugin catalog writes the branch and commit through the GitHub REST API instead of syncing the fork, so its token needs only `public_repo` (syncing upstream workflow changes required the `workflow` scope and failed for v1.6.0).

## v1.6.0 — 2026-12-07

### Added

- `shipframe mcp` runs ShipFrame as a read-only MCP server over stdio, so any MCP client (Claude Desktop, Cursor, VS Code, Windsurf, Zed, Codex, Gemini CLI) gets the workflows with one config line. It exposes the `route` tool (intent, ordered workflow and skills for a request), `list_skills`, `get_skill`, one prompt per skill, and `shipframe://` resources for the skills and routing table. No dependencies, no file writes, no network. Setup: `docs/mcp.md`.

### Changed

- The ChatGPT/Codex plugin bundle now ships every skill (44, up from a fixed list of 32; the portal still shows 24). `scripts/build-openai-plugin.py` reads `skills/*/SKILL.md`, so new skills join the bundle automatically.
- The Claude plugin has a listing icon (`.claude-plugin/icon.png`) and passes the plugin-directory checks of `claude plugin validate --strict`; the README shows the one-step `/plugin install` line.
- Refreshed the OpenAI and Claude directory submission packets.

## v1.5.1 — 2026-12-07

### Fixed

- The Hermes plugin catalog's install scan rated ShipFrame `dangerous` since v1.3.0: it read the angle-bracket placeholder before `/AGENTS.md` in the installer help, `docs/agents.md` and this changelog as a shell redirect into an agent config file. The text now says `PROJECT_DIR/AGENTS.md`, `hermes plugins validate .` passes again, and `scripts/check-contracts.py` fails CI if the pattern comes back.

## v1.5.0 — 2026-12-07

### Added

- `shipframe doctor` says when a newer ShipFrame is on npm and how to upgrade. It is a single read-only request to the public npm registry with a 3-second limit, sends no identifiers, stays silent offline, and is disabled with `SHIPFRAME_NO_UPDATE_CHECK=1`.
- Release workflow: a sha-bump PR on the Hermes plugin catalog (needs the `HERMES_CATALOG_TOKEN` secret) and, for stable tags, a post-release checklist issue to update every platform and the maintainer's own installs.

## v1.4.2 — 2026-12-07

### Changed

- New ShipFrame logo — a ship inside a frame — in the README (light/dark), the OpenAI/Codex plugin bundle icon, and `docs/assets/brand/` with usage notes in `docs/brand.md`.
- README: universal lockup (readable on light and dark) and a "How it fits together" diagram of the hooks, orchestrator, agents, review, evidence and PR.
- Release workflow: the Homebrew tap and landing bump jobs finish green with a notice when they already match the tag.

## v1.4.1 — 2026-12-07

### Changed

- The README shows a real recorded run (Codex fixes `shipframe-demo#1` test-first and opens a draft PR with evidence) with an absolute image URL, so it also renders on the npm package page.
- `shipframe help` and a successful `shipframe install` point to the [shipframe-demo](https://github.com/juanitourquiza/shipframe-demo) repo to try ShipFrame on a real issue.

## v1.4.0 — 2026-12-07

ShipFrame now installs natively on Windows (Git Bash, no WSL required), and the prompt fast path is measured by a behavioral eval in CI.

### Added

- Prompt router eval: `evals/router/cases.json` holds 126 English, Spanish, and mixed prompts covering all 23 routing intents plus negative and held-out cases, with outcomes taken from the documented fast-path behavior. `node evals/router/run.js` prints per-intent results, a confusion table, misroutes, and accuracy (100% after the router fixes below; 79.5% before), and fails below a 95% threshold or on any `must` misroute. CI runs it on Linux. See `docs/evals.md`.
- Native Windows support for `npx shipframe install --claude|--codex|--opencode|--agents`
  from PowerShell or CMD, without WSL. The npm CLI runs `install.sh` with Git for
  Windows bash (never the WSL `System32\bash.exe` launcher; override with
  `SHIPFRAME_BASH`), passes forward-slash paths, and points `releases/current` with
  a directory junction. Under Git Bash the installer requests native symlinks
  (`MSYS=winsymlinks:nativestrict`) and falls back to copies marked with
  `.shipframe-copy` when symlinks are not permitted; upgrade and repair refresh
  them, doctor counts them, and uninstall removes only marked copies. See the
  Windows section in `docs/install.md`.
- CI runs the npm CLI test and an `--agents` / `--codex` install, upgrade, doctor,
  and uninstall smoke check on `windows-latest`.

### Fixed

- The prompt fast path routed "Don't use ShipFrame ..." / "No uses ShipFrame ..." prompts because it matched "use ShipFrame". Declining ShipFrame (`don't use`, `do not use`, `never use`, `without`, `no uses`, `sin`) now bypasses routing.
- The Spanish imperatives `despliega`, `migra`, and `refactoriza` now count as work verbs, like `arregla` and `revisa` already did.
- The prompt fast path missed common work requests (rename, audit, bump, sync, proofread, handoff, wiki, accessibility, Storybook, and Spanish equivalents) and bug/incident reports without an explicit request; it also routed plain questions about work ("What does the deploy script do?", "¿cómo funciona el deploy?"). Generic verbs (write, run, check, haz) now only count next to a work noun.

## v1.3.1 — 2026-12-06

### Fixed

- `npx shipframe install …` failed with `ENOENT … .shipframe-npm-release`: the copy filter skipped every file because npx installs the package under a `node_modules` directory. The filter now only skips `node_modules` inside the package, and `tests/test-npm-cli.js` runs from an npx-like `node_modules/shipframe` layout.

## v1.3.0 — 2026-12-06

This release makes ShipFrame usable by more teams and more agents: no tracker
is required, AGENTS.md agents are supported, and installs survive upgrades.

### Added
- `install --agents`: a generic target for AGENTS.md / Agent Skills hosts
  (Cursor, Gemini CLI, GitHub Copilot, Windsurf, Cline, Amp, Goose, Zed, ...).
  It links skills into `~/.agents/skills` and adds a managed workflow block to
  `PROJECT_DIR/AGENTS.md`. See `docs/agents.md`.
- `upgrade` re-runs install for every target recorded in the install state, and
  `--version` prints the installed version. The Homebrew wrapper adds
  `shipframe upgrade`, `doctor`, `uninstall`, and `--version`.
- npm distribution: `npx shipframe install --<target>`. The CLI copies itself to
  a version-stable directory so links survive npx cache cleanup.
- Tracker-agnostic tickets: GitHub Issues by default, plus GitLab, Jira, Linear,
  ClickUp, or no tracker (local `.shipframe/tasks/<slug>.md`). Configure with
  `tracker:` / `tracker_project:` in the project profile or `AGENTS.md`; see
  `docs/trackers.md`. Skills accept `--tracker`.
- Technology packs: the 13 existing packs now share Detect / Commands / Review
  focus / Release-verify / Docs sections, and eight new packs cover Django,
  Rails, Spring Boot, .NET, Vue/Nuxt, SvelteKit, Flutter, and Terraform.
  `init-project` detects them. Catalog: `docs/project-packs.md`.
- Release automation: `scripts/release-version.cjs` keeps manifests in sync, and
  a tag-triggered workflow verifies the version, publishes the GitHub Release
  with assets, publishes to npm, and opens tap and landing bump PRs.
- CI now also runs the GitLab review, PR-platform detection, project-memory, and
  npm CLI tests.

### Changed
- The README is a short quickstart. Detailed docs moved to `docs/install.md`,
  `docs/skills.md`, `docs/workflows.md`, `docs/project-profiles.md`, and
  `docs/pr-review.md`; the Spanish guide moved to `README.es.md`. The doctor and
  routing parity checks read the new files.
- The one-line installer checks out the latest stable release tag instead of
  unreleased `main`. `SHIPFRAME_REF` selects another tag or branch.
- The ClickUp MCP server is no longer registered by the Claude Code plugin.
  ClickUp users connect it with
  `claude mcp add --transport http clickup https://mcp.clickup.com/mcp`.
- `create-issue` creates one ticket in the resolved tracker; mirroring to a
  GitHub/GitLab issue is opt-in. Branches use the ticket key
  (`feat/ABC-142-...`, `feat/142-...`) and PRs use the tracker's closing syntax
  (`Closes #n`, Jira/Linear keys, ClickUp URLs).
- `templates/clickup/` moved to tracker-neutral `templates/tasks/`.
- Removed the empty marketplace owner email and the `clickup` keyword from the
  plugin manifests.

### Fixed
- Homebrew: the wrapper runs the installer from the version-stable
  `opt_libexec` path (exported as `SHIPFRAME_SOURCE_DIR`), so Codex, OpenCode,
  and Agent Skills links keep resolving after `brew upgrade` and `brew cleanup`.
  Run `shipframe upgrade` once after upgrading to re-link older installs.
- Claude Code plugin: removed the `SubagentStart` hook that asked the model to
  record an "analytics trace" no tool could record.
- The Codex routing table no longer has a blank line splitting it in two.

## v1.2.0 — 2026-11-14

### Added
- `install.sh --star` (also available as `shipframe star` with the Homebrew
  wrapper): stars `juanitourquiza/shipframe` with the user's authenticated
  `gh` CLI login. The action only runs when invoked explicitly; it never stars
  automatically and falls back to printing the repository link when `gh` is
  missing, unauthenticated, or lacks the `public_repo` scope.
- A one-time, interactive-only star prompt at the end of a successful install.
  It is skipped entirely in CI, non-interactive shells, when `--no-star-ask` is
  passed, and when `SHIPFRAME_NO_STAR_ASK=1`; the once-per-machine marker lives
  at `${XDG_STATE_HOME:-~/.local/state}/shipframe/star-ask.once` and is removed
  by `--uninstall --purge`.
- Non-interactive installs (such as `curl | bash`) print the repository link
  once without prompting or blocking.

## v1.1.1 — 2026-10-29

### Fixed
- The GitLab MR review template no longer declares the `.post` stage, which
  GitLab could reject at pipeline creation time; the job now runs in the
  standard `test` stage. If your `.gitlab-ci.yml` overrides `stages:`, include
  `test`.
- The GitLab MR review job installs `git` at runtime because `python:3.12-slim`
  ships without it; previously `git fetch`/`git show` failed inside the job.
- GitLab users who installed the reviewer before v1.1.1 should re-run the
  installer to refresh `.gitlab/ci/shipframe-review.yml`; the include wiring is
  idempotent.

## v1.1.0 — 2026-10-23

### Added
- Extend the opt-in AI PR reviewer to GitLab Merge Requests with origin-based
  GitHub/GitLab detection, idempotent `.gitlab-ci.yml` wiring, and a GitLab Notes
  API integration. The installer asks whether to enable it and lets users
  override the suggested model.
- Add GitLab CI/CD secret guidance and trusted-contributor/fork-MR safeguards;
  only project MRs are reviewed, comments are updated in place, and the job
  never pushes code.

## v1.0.0 — 2026-10-23

### Added
- Opt-in AI PR reviewer: `install.sh --pr-review <provider>` installs a GitHub
  Actions gatekeeper (`.github/workflows/shipframe-review.yml` +
  `scripts/sf_pr_review.py`) that reviews each pull request with the user's
  provider (nan-builders, claude, openai, or any custom OpenAI-compatible
  endpoint), enforces `.shipframe/profile.md` conventions when present, and
  keeps one updating comment per PR. Fork PRs are skipped; the workflow only
  comments and cannot push code.

### Fixed
- Installer test suite is now shellcheck-clean (SC2034 in the interactive
  `--pr-review` prompt) and exercises the reviewer: provider validation,
  custom-provider env requirements, templated workflow contents, template/copy
  sync, and artifact removal on uninstall. Uninstall tests pass an explicit
  `--project-dir` so they no longer touch the repository checkout.
- Flag values (`--project-dir`, `--opencode-model`, `--pr-review`) error
  cleanly when given as the last argument instead of failing on an unbound
  variable under `set -u`.
- Reviewer script: comment lookup paginates past 100 comments, non-JSON
  provider responses raise a descriptive error, the prompt fence tolerates
  triple-backtick diffs, and provider read timeouts retry once more with the
  job timeout raised to 45 minutes. Transient provider connection resets
  (`RemoteDisconnected`) now retry with backoff, and any failure is surfaced
  as a check-run annotation with its real cause. If the existing review
  comment cannot be updated (404/410), the reviewer posts a fresh one instead
  of failing.
- Security: the workflow pins `scripts/sf_pr_review.py` to the base branch
  before running it, so a same-repo PR cannot tamper with the reviewer to
  exfiltrate `SF_REVIEW_API_KEY` (the fork guard alone did not cover this).
- Correctness: a missing or empty diff now fails the review (fail closed)
  instead of letting the model post a false approval; the diff step no
  longer swallows git errors with `|| true`.
- Hardening: interactive provider choice is validated, double quotes are
  rejected in custom base URL/model (they broke the generated workflow),
  the `::error` annotation collapses newlines, stale review comments are
  deleted so only one remains, uninstall removes now-empty directories, and
  the help documents that `--pr-review` requires an install target.

## v0.8.4 — 2026-10-12

### Changed
- Raised the code-review quality bar with concrete materiality criteria, scoped findings, and consistent severity across review phases, without mandating line-count or design-pattern rules.
- Updated the Axis-Human upstream notice to reflect its currently published MIT license while retaining source attribution.

## v0.8.3 — 2026-10-07

### Fixed
- Enforced read-only permissions for the reviewer agent, preventing shell access and restricting review tools to read-only operations.

## v0.8.2 — 2026-10-06

### Fixed
- Enforced normalized routing parity across Codex, README, and Claude/OpenCode orchestrator paths, including QA conditions and host-agent expansions.
- Corrected the refactor workflow to include the QA/TDD gate for non-trivial code changes.

### Changed
- Versioned routing metadata as schema v2 and documented aliases and host variants.

## v0.8.1 — 2026-10-05

### Added
- Added opt-in native Codex subagent roles for read-only code exploration and independent diff review; the installer preserves user configuration and unmanaged profiles.
- Updated Codex workflow guidance to use native child agents when available and report honestly when delegation cannot be performed.


## v0.8.0 — 2026-10-03

### Added
- Added opt-in Git-backed project memory at `.shipframe/memory/` with repository-local consent, provenance-aware refresh/curation, and explicit GitHub Draft PR safeguards; Engram remains recommended, optional, and independent.
- Added installer guidance and consistent project-memory setup routing across Claude Code, Codex CLI, OpenCode, OpenWork, and the curated OpenAI/Codex plugin.
- Added regression coverage for consent-state isolation, memory workflow privacy boundaries, installer suggestions, and safe handling of Git-config sandbox restrictions.


## v0.7.4 — 2026-10-01

### Fixed
- Install OpenWork skills as managed physical folders so its Library indexes them; preserve modified/unmanaged folders and restore prior Claude skill links only when appropriate.

## v0.7.3 — 2026-10-01

### Fixed
- Installed the shared ShipFrame skill catalog under `~/.claude/skills` for Claude Code and OpenWork discovery; included it in doctor, repair, and uninstall flows.

## v0.7.2 — 2026-10-01

### Added
- Added a CI checker for required skill and agent metadata, naming consistency, and actionable diagnostics.
- Formalized the QA `small` fast path as reduced test depth only, with risk exclusions and mandatory independent final review.

## v0.7.1 — 2026-09-30

### Fixed
- Kept `--repair` read-only unless `--yes` is explicitly supplied, including Codex and OpenCode targets.
- Safely read plugin version metadata from checkout paths containing spaces or apostrophes.
- Corrected broken resource references in the bug-diagnosis and wiki-init skills.

## v0.7.0 — 2026-09-29

### Added
- Added a preventive security-hardening workflow with conditional implementation guidance, distinct from evidence-based security review.
- Routed natural English and Spanish hardening requests through the advisory prompt fast path.

### Changed
- Expanded the curated ChatGPT/Codex plugin bundle to 31 selected skills.

## v0.6.1 — 2026-09-25

### Added
- Added JavaScript, TypeScript, PHP, Node.js, React/Vite, Python, and Rust technology packs; expanded the existing Angular and Laravel packs and added stack-based pack suggestions in `init-project`.
- Added opt-in, project-aware Context MCP guidance to `init-project` and version-matched documentation steps to `live-docs`.

### Changed
- Reclassified starter guidance as technology packs (language/runtime vs framework/build) and clarified that Context supplies version-aware reference docs rather than pack workflows.

## v0.6.0 — 2026-09-25

This consolidated release closes the four-wave roadmap; the intermediate wave labels were planning targets, not separately published artifacts.

### Added
- Added scoped security review, end-to-end verification, dependency upgrade, API contract review, incident response, and memory curation skills, with bilingual intent guidance and host limits.
- Added starter project packs for Next.js, NestJS, FastAPI, and Go, plus incident runbook and postmortem templates.
- Centralized workflow intent sequences in `routing.json` and added parity coverage for Codex, README, and orchestrator routing.

### Changed
- Added optional, change-triggered performance checks and migration guidance to release workflows; expanded the curated plugin bundle to 30 selected skills.
- Updated OpenCode v2 activation guidance and added environment-doctor checks for missing, invalid, or disabled local router plugins.

### Fixed
- Made the OpenCode prompt-router plugin load from symlinked install paths (such as the Homebrew Cellar) by importing `@opencode/plugin` as a type only, so OpenCode no longer reports `Plugin failed: .../shipframe-prompt-router`.
- Return the OpenCode context-hook cleanup callback so unloading the plugin disposes its registration and clears per-session deduplication state.

## v0.4.8 — 2026-09-23

### Added
- Added an advisory cross-host prompt fast path for Claude Code, Codex CLI, and OpenCode, with bypass, suggest, and route outcomes.
- Added explicit opt-in host adapters; Codex requires trusted hooks and OpenCode plugin registration remains user-controlled.


## v0.4.7 — 2026-09-23

### Fixed
- Aligned Claude plugin and marketplace metadata for the next release without rewriting the existing v0.4.6 tag.
- Updated OpenCode MCP setup guidance for the v2 `mcp.servers` configuration shape.
- Hardened installer preflight, target handling, legacy settings backup, and converted-agent tool parsing.
- Added missing installer regression coverage to CI and corrected the wiki index table.

## v0.4.6 — 2026-09-22

### Added
- Recommended optional Context MCP for Live Docs and added target-specific setup guidance for Claude Code, Codex CLI, and OpenCode.

### Changed
- Kept installation and doctor non-blocking when Context MCP is absent; no package installation or client configuration changes occur automatically.
- Preserved `--sync-docs` as labeled legacy/advanced compatibility.

## v0.4.5 — 2026-09-16

### Added
- Published the Herdr local workflow plugin as an official ShipFrame surface with GitHub subdirectory install docs.
- Added the `herdr-plugin` marketplace/repository topic for Herdr discovery.

### Changed
- Clarified that Homebrew installs the base ShipFrame toolkit, while Herdr integration is installed separately with `herdr plugin install`.

## v0.4.4 — 2026-09-08

### Added
- Added optional `proof-runner` skill for running explicit `Verify:` commands from plans/checklists and reporting only exit-0 proof.

### Changed
- Expanded the curated ChatGPT/Codex plugin bundle from 23 to 24 public ShipFrame skills.
- Documented proof-running as an optional high-risk change/release/client-work guardrail alongside evidence audits and deploy evidence.


## v0.4.3 — 2026-09-03

### Added
- Added `evidence-audit` to classify delivery claims as verified, partially verified, or unverified.
- Added the OpenAI/Codex plugin build test to CI so curated bundle drift is caught automatically.

### Changed
- Expanded the curated ChatGPT/Codex plugin bundle from 22 to 23 public ShipFrame skills.
- Updated release documentation to emphasize evidence-honest claims.


## v0.4.2 — 2026-08-21

### Added
- Expanded the curated OpenAI/Codex plugin bundle from 12 to 22 public ShipFrame skills.
- Added TDD, research, accessibility, frontend/backend release, MCP debugging, README generation, and codebase design workflows to the plugin distribution.

### Changed
- Updated OpenAI/Codex plugin metadata and docs to describe the curated ChatGPT/Codex plugin separately from the full GitHub/Homebrew toolkit.


## v0.4.1 — 2026-08-20

### Added
- Added skills-picker discovery docs for Claude Code, Codex CLI, and OpenCode.
- Added Codex Agent Skills symlinks in `~/.agents/skills` while preserving `~/.codex/skills` compatibility.

### Changed
- Shortened skill frontmatter descriptions so host skill pickers can match ShipFrame skills more reliably.
- Updated README skill/routing documentation to cover skills-picker invocation.

## v0.4.0 — 2026-08-20

### Added
- Added read-only installer diagnostics with `--doctor` and CI-safe `--doctor --repo-only`.
- Added dry-run-first `--repair` and `--uninstall` flows with `--yes` to apply changes.
- Added ShipFrame install ownership state at `${XDG_STATE_HOME:-~/.local/state}/shipframe/install-state.json`.
- Added installer regression tests under `tests/test-install.sh` and GitHub Actions CI for Linux/macOS.
- Added Codex managed block version marker: `shipframe-block-version: 1`.

### Changed
- Claude Code hooks are now treated as plugin-managed through `hooks/hooks.json`; legacy exact hooks in `~/.claude/settings.json` are removed only via repair/uninstall.
- OpenCode converted agents inherit the user's global OpenCode model by default. Explicit model overrides require `--opencode-model provider/model`.
- Claude agent model fields now use stable aliases (`opus`, `sonnet`) instead of date/version-specific IDs.
- Codex installer leaves `~/.codex/config.toml` and model selection untouched.

### Fixed
- Removed unsupported top-level `license` from `.claude-plugin/marketplace.json`.
- Updated README skill/routing documentation to cover the current skill catalog and Codex workflow.

### Deferred
- `profile-lint` and `security-audit` skills move to v0.4.1 after the profile schema contract is finalized.
- Provider abstraction for ClickUp/GitHub Issues/Linear, new routing intents, and full Next/Nest project packs move to v0.5.
