# ShipFrame workflows and routing

## Codex workflow

Codex supports native subagents in compatible CLI/runtime configurations. ShipFrame installs a routing table into `~/.codex/AGENTS.md`; it does not modify user-owned `config.toml` or enable experimental settings. For substantive, separable work, the workflow asks the host to use native delegation when available and an independent read-only review after non-trivial implementation. Trivial tasks remain in the primary agent. If the host cannot actually delegate, it must say so and must not claim independent review.

The Codex agent classifies each request and runs the matching skills in order:

Codex documents custom native roles in [its subagents guide](https://developers.openai.com/codex/subagents). For compatible Codex versions, `--codex --codex-agents` also
installs optional `shipframe_explorer` and `shipframe_reviewer` role files under
`~/.codex/agents/`. The explorer is read-only; the reviewer is read-only and
independent. These files are installed only by explicit choice, can be repaired
with `--repair --codex --codex-agents`, and are removed by `--uninstall --codex --yes` only when marked ShipFrame-managed. Existing `config.toml` and unmanaged
agent files are preserved. If native agents cannot actually run, report that
instead of claiming delegated work.

| Intent | Skill sequence |
|---|---|
| `new_feature` | `project-memory-refresh` → `feature-discovery` → `plan-expert` |
| `quick_task` | `project-memory-refresh` → `plan-expert` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `implementation` | `project-memory-refresh` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `refactor` | `project-memory-refresh` → `codebase-design` → `plan-expert` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `bug` | `project-memory-refresh` → `bug-diagnosis` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `release` | `project-profile` → `project-release` → `deploy-evidence` |
| `evidence_audit` | `project-memory-refresh` → `evidence-audit` |
| `research` | `project-memory-refresh` → `research` |
| `design_system` | `project-memory-refresh` → `design-system-setup` |
| `accessibility_audit` | `project-memory-refresh` → `a11y-auditor` → `implement-task` if fixes are requested |
| `copy_review` | `project-memory-refresh` → `client-copy-review` |
| `mcp_debugging` | `project-memory-refresh` → `mcp-debugging` |
| `security_review` | `project-memory-refresh` → `security-review` |
| `security_hardening` | `project-memory-refresh` → `security-hardening` → `implement-task` if fixes are requested |
| `e2e_test` | `project-memory-refresh` → `e2e-verify` |
| `deps_upgrade` | `project-memory-refresh` → `dependency-upgrade` → `code-review` |
| `api_change` | `project-memory-refresh` → `api-contract-review` |
| `incident` | `project-memory-refresh` → `incident-response` |
| `memory_setup` | `project-memory-init` |
| `memory_curate` | `project-memory-refresh` → `memory-curator` |
| `handoff` | `handoff` |
| `code_review` | `code-review` |
| `wiki_management` | `wiki-query` · `wiki-sync` · `wiki-init` |

`routing.json` is the canonical routing contract. See [routing parity](docs/routing-parity.md) for aliases, host-specific agent variants, and validation.

## Recommended team workflow

1. Add a project profile to the repo.
2. Run `project-memory-refresh` before non-trivial work.
3. Use `feature-discovery` for unclear features.
4. Use `plan-expert` for ticket breakdown.
5. Use `implement-task` only after scope is clear.
6. Run `code-review` before commit/PR/MR.
7. For releases, run `project-release` and require `deploy-evidence` before saying the release is complete.
8. For high-risk changes, releases, or client work, optionally run `proof-runner` on checklists that include `Verify:` commands before saying individual steps are done.

## Documentation maintenance

ShipFrame treats documentation as part of the shipped change. When a change
affects installer behavior, user-facing commands, workflow routing, public skill
behavior, release process, or project conventions, update the README and any
related repo documentation in the same commit/release.

### Optional Live Docs with Context MCP

The optional `live-docs` skill consults documentation compatible with dependency versions before changes that use external APIs. ShipFrame recommends Context MCP for local, versioned library docs, but ShipFrame works normally without it and never installs tools or changes MCP configuration automatically.

Enable Context only when you want the extra Live Docs provider:

```bash
npm install -g @neuledge/context
claude mcp add context -- context serve
codex mcp add context -- context serve
# OpenCode v2: add command ["context", "serve"] under mcp.servers.context in ~/.config/opencode/opencode.json
```

Validate the optional setup with:

```bash
./install.sh --doctor
```

Advanced legacy note: `./install.sh --sync-docs` still exists for older explicit manifests, but it is no longer the recommended setup path.

---

[← Back to README](../README.md)
