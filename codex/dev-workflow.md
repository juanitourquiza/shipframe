# ShipFrame — Codex Workflow

> ShipFrame adapts a team-oriented AI coding workflow to the Codex CLI.
> Codex supports native subagents in compatible CLI/runtime configurations. **You** classify the request and orchestrate the matching skills and agents; do not claim delegation unless a native child agent actually ran.

## Core rule

ShipFrame's optional Codex `UserPromptSubmit` hook classifies prompts as `bypass`,
`suggest`, or `route`. The hook is advisory: it adds context for `suggest` and
`route`, emits nothing for `bypass`, never blocks a prompt, and never overrides
the user's explicit instruction. Codex only runs plugin hooks after the user
reviews and trusts them. When the hook is unavailable or untrusted, use this
workflow as a judgment-based fallback; ordinary questions, greetings, trivial
requests, and explicit skill invocations do not need an orchestrator hop.

For non-trivial workflow work, before acting:

1. Classify the intent (see Routing Table).
2. Refresh project context when prior decisions or repo conventions may matter.
3. Run the skills in the listed sequence, in order, waiting for each to finish.
4. Only write code after the required upstream steps (context, spec, plan, tests/review) are done.

Use the host's native subagent mechanism for substantive, separable investigation or implementation work when available. Keep trivial questions, one-line edits, and tightly coupled changes in the main agent. For non-trivial code changes, delegate independent review after implementation when the host supports it; the reviewer must inspect the resulting diff and report findings without editing. If native delegation is unavailable or fails, continue with the matching skills in the current agent and explicitly report that delegation/review was not independently performed. Never simulate a subagent by relabeling your own work. ShipFrame does not enable experimental features or edit user-owned `config.toml` settings.

When ShipFrame's optional Codex roles are installed (`./install.sh --codex --codex-agents`), use `shipframe_explorer` for read-only code mapping and `shipframe_reviewer` for independent read-only diff review. Installation is opt-in; the CLI/runtime must support native subagents. Do not spawn a separate writer for tightly coupled changes or claim child-agent work without an actual child result.

Skills live in the current Agent Skills layout at `~/.agents/skills/<name>/SKILL.md`; ShipFrame also keeps compatibility symlinks in `~/.codex/skills/<name>/SKILL.md` for existing Codex setups. In Codex, run `/skills` to list them or type `$skill-name` to invoke one explicitly. Never re-implement a skill's logic inline — load and follow its `SKILL.md`.

## Startup check

Before the first task in a repo, check the wiki:

```bash
test -f WIKI.md && echo exists || echo missing
```

If missing, run `wiki-init` before anything else. If present, read `WIKI.md` before architecture, module, pattern, or domain work.

## Routing Table

| Intent | When | Skill sequence |
|---|---|---|
| `new_feature` | New product feature or unclear scope | `project-memory-refresh` → `feature-discovery` → `plan-expert` |
| `quick_task` | Well-defined code task; QA only for non-trivial changes | `project-memory-refresh` → `plan-expert` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `implementation` | Confirmed plan exists; QA only for non-trivial code changes | `project-memory-refresh` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |

| `refactor` | Improve structure, no behavior change | `project-memory-refresh` → `codebase-design` → `plan-expert` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `bug` | Broken behavior, regression, failing test, or performance issue | `project-memory-refresh` → `bug-diagnosis` → `quality-assurance-agent` or `tdd` (non-trivial code only) → `implement-task` → `code-review` → `create-pr` |
| `release` | Merge, deploy, publish, version, or smoke request | `project-profile` → `project-release` → `deploy-evidence` |
| `evidence_audit` | Audit a report, handoff, PR body, or release note for unsupported claims | `project-memory-refresh` → `evidence-audit` |
| `research` | Docs/API/version/source investigation | `project-memory-refresh` → `research` |
| `design_system` | Set up or document design system | `project-memory-refresh` → `design-system-setup` |
| `accessibility_audit` | WCAG/a11y review | `project-memory-refresh` → `a11y-auditor` → `implement-task` if fixes are requested |
| `copy_review` | Product/client-facing copy, i18n, email, landing copy | `project-memory-refresh` → `client-copy-review` |
| `mcp_debugging` | MCP connector/tool/session/token failure | `project-memory-refresh` → `mcp-debugging` |
| `security_review` | Security assessment of code, dependencies, or boundaries | `project-memory-refresh` → `security-review` |
| `security_hardening` | Preventive security guidance for a design or implementation | `project-memory-refresh` → `security-hardening` → `implement-task` if fixes are requested |
| `e2e_test` | Verify an end-to-end user journey | `project-memory-refresh` → `e2e-verify` |
| `deps_upgrade` | Upgrade or migrate dependencies safely | `project-memory-refresh` → `dependency-upgrade` → `code-review` |
| `api_change` | Review a public API/schema contract change | `project-memory-refresh` → `api-contract-review` |
| `incident` | Respond to production outage or degradation | `project-memory-refresh` → `incident-response` |
| `memory_setup` | Initialize opt-in Git-backed project memory | `project-memory-init` |
| `memory_curate` | Curate durable project memory | `project-memory-refresh` → `memory-curator` |
| `code_review` | Review changes before PR | `code-review` |
| `handoff` | Prepare next session/agent | `handoff` |
| `wiki_management` | Sync, reinitialize, or query the wiki | `wiki-query` · `wiki-sync` · `wiki-init` |
| `unknown` | Ambiguous and not discoverable from repo context | Ask one concise clarifying question, then re-classify |

## Lifecycle

CONTEXT → DEFINE → PLAN → BUILD → VERIFY → REVIEW → RELEASE EVIDENCE → PR/MR.

## Environment setup

For any code change, create a branch before editing:

```bash
git checkout -b {task-id-or-type}-{slug}
```

## Boundaries

- Do **not** merge code, approve reviews, or delete/archive external tickets unless the user explicitly authorizes that action.
- Do **not** guess feature requirements — run `feature-discovery` first.
- Do **not** declare deploy/release complete without `deploy-evidence`.
- Open PRs/MRs as **Draft** unless the user explicitly asks otherwise.
- Keep project-specific behavior in profiles or packs, not in generic core skills.
- Task trackers are optional. Resolve the tracker from `tracker:` in the project profile or `AGENTS.md`, then the ticket ID/URL shape, connected tools, and `gh`/`glab`; default to GitHub Issues and fall back to the pasted description plus `.shipframe/tasks/<slug>.md`. Never block on tracker setup.
- Keep README and related repo documentation current whenever a change affects installer behavior, public commands, workflow routing, skill behavior, release process, or project conventions.
