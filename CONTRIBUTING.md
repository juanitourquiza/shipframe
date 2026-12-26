# Contributing to ShipFrame

Thanks for helping improve ShipFrame. Good first contributions: a new or deeper
[technology pack](docs/project-packs.md), a host note in
[docs/agents.md](docs/agents.md), a tracker improvement in
[docs/trackers.md](docs/trackers.md), or an issue labelled `good first issue`.

## Ground rules

1. Open an issue for substantial changes so scope and compatibility can be discussed.
2. Keep the generic core team-friendly; project-specific behavior belongs in opt-in profiles or packs.
3. Keep tools optional: no skill may require a specific tracker, MCP server, or paid service.
4. Update affected documentation and tests with behavior or workflow changes.
5. Run the checks below and include their results in the pull request.
6. Open a draft pull request when the work is not ready for final review; explain scope, verification, and any remaining gaps.

Please do not include credentials, private tokens, or customer data in issues or pull requests.

## Repository structure

```text
shipframe/
├── skills/                 # Installable flat skill directories (skills/<name>/SKILL.md)
├── agents/                 # Claude-shaped agents and the orchestrator
├── agents-md/              # Workflow block for AGENTS.md-compatible agents (--agents)
├── codex/                  # Codex routing workflow and optional native agent roles
├── opencode/               # OpenCode prompt-router plugin
├── hooks/                  # Claude Code / Codex prompt-router hooks
├── templates/              # PR, issue, task, review-CI, and wiki templates
├── project-packs/          # Optional technology packs and profile starters
├── docs/                   # User documentation (install, skills, workflows, trackers, ...)
├── scripts/                # Build, release, and doctor helpers
├── tests/                  # Installer, contract, routing, and packaging tests
├── bin/shipframe.js        # npm / npx entry point
├── .claude-plugin/         # Claude plugin metadata
├── plugin.yaml, __init__.py  # Hermes Agent plugin manifest and entrypoint
├── routing.json            # Canonical intent → skill sequence table
└── install.sh              # Multi-tool installer
```

Skills stay flat under `skills/<name>/SKILL.md` because the installer links each
skill directory into the target tool.

## Writing a skill

1. Create `skills/<name>/SKILL.md` with frontmatter:

   ```markdown
   ---
   name: <name>                # must match the directory name
   description: <one sentence, ≤180 characters, says when to use it>
   ---
   ```

   The description is what agents match against, so lead with the trigger
   ("Review API contract changes for …"), not the implementation.
2. Write the body as instructions to an agent: inputs it needs, ordered steps,
   the evidence it must show, and what it must not do. Prefer short checklists
   to prose. Keep host-specific details in a "Host limits" section.
3. If the skill handles tickets, follow [docs/trackers.md](docs/trackers.md)
   instead of naming one tracker.
4. Add it to [docs/skills.md](docs/skills.md). If it belongs in a workflow,
   update `routing.json`, `docs/workflows.md`, `codex/dev-workflow.md`,
   `agents-md/shipframe-workflow.md`, and `agents/orchestrator-agent.md` together —
   `tests/test-routing-parity.js` checks they agree.

## Checks

```bash
python3 scripts/check-contracts.py
./tests/test-install.sh
node tests/test-routing-parity.js
node --test tests/test-prompt-router.js tests/test-orchestrator-guard.js
node evals/router/run.js            # prompt router eval, see docs/evals.md
./tests/test-project-packs.sh
node tests/test-npm-cli.js
./install.sh --doctor --repo-only
```

CI runs the full list in [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

## Releasing (maintainers)

1. `node scripts/release-version.cjs set X.Y.Z` and add a `## vX.Y.Z — date`
   section to `CHANGELOG.md`.
2. Merge, then push the `vX.Y.Z` tag. The release workflow verifies the version,
   publishes the GitHub Release, publishes to npm (Trusted Publishing when the
   repository variable `NPM_TRUSTED_PUBLISHING=true`, otherwise an `NPM_TOKEN`
   secret), and opens bump PRs on the Homebrew tap and landing site (when the
   `SUITE_BUMP_TOKEN` secret is set) and a sha-bump PR on the Hermes plugin
   catalog `NousResearch/hermes-agent` (when the `HERMES_CATALOG_TOKEN` secret,
   a classic token with `public_repo` and `workflow`, is set).
3. For stable tags the workflow then opens a "Post-release vX.Y.Z" issue with
   the checklist for every platform (tap, landing, Hermes, ChatGPT/Codex bundle)
   and for updating your own installs (Homebrew, Claude Code plugin, Hermes,
   Herdr). Close it when every box is checked.
