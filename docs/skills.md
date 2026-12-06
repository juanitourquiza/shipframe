# ShipFrame skills catalog

Every skill ShipFrame installs, grouped by purpose. Skills are plain `SKILL.md` files, so any agent that reads Agent Skills can load them.

## Core workflow skills

For non-trivial code changes, run the QA agent after planning when the host supports it; otherwise use the `tdd` skill. QA does not require ClickUp: without tracker access, it returns a local test manifest.

No task tracker is required. ShipFrame resolves GitHub Issues, GitLab, Jira,
Linear, or ClickUp from your profile, ticket links, or connected tools, and falls
back to a local Markdown task file — see [trackers.md](trackers.md). ClickUp
users connect its MCP server themselves:
`claude mcp add --transport http clickup https://mcp.clickup.com/mcp`.

| Skill | What it does |
|---|---|
| `init-project` | Scans a repo, records detected stack context, and suggests matching optional technology packs. |
| `project-memory-refresh` | Reads WIKI/AGENTS/git state before non-trivial work. |
| `feature-discovery` | Gathers requirements through structured questioning. |
| `plan-expert` | Breaks work into ordered, actionable subtasks. |
| `planning-features` | Runs feature discovery and planning as one feature-planning pipeline. |
| `implement-task` | Implements a scoped task, verifies it, commits, and prepares a PR/MR. |
| `code-review` | Two-phase review: fast checks plus structural/SOLID audit. |
| `create-task` | Turns raw input into a ticket for your tracker (GitHub Issues, GitLab, Jira, Linear, ClickUp) or a local task file. |
| `create-issue` | Triage flow for bugs/issues. |
| `create-pr` | Opens a draft PR/MR with a populated template from git context. |
| `generate-readme` | Generates a team-ready README by scanning the current codebase. |
| `live-docs` | Consults version-compatible external library documentation before API-dependent changes. |
| `security-review` | Reviews security risks using scoped scans and evidence-based triage. |
| `security-hardening` | Applies preventive security controls to designs and implementation changes. |
| `e2e-verify` | Defines and verifies end-to-end journeys with explicit test data and criteria. |
| `dependency-upgrade` | Plans safe dependency updates with compatibility and rollback evidence. |
| `api-contract-review` | Assesses API compatibility, validation, and consumer impact. |
| `incident-response` | Starts with operational access checks, then coordinates evidence-led response. |
| `memory-curator` | Curates verified, durable project memory while excluding sensitive data. |
| `project-memory-init` | Opt-in setup for minimal Git-backed project memory with safe, reviewed GitHub publication. |

## Optional technology packs

Stack-specific review and release guidance lives in [`project-packs/`](../project-packs/). See the [project packs catalog](project-packs.md) for the full list.

## Engineering discipline skills

| Skill | What it does |
|---|---|
| `domain-modeling` | Builds glossary/ADRs and sharpens project language. |
| `codebase-design` | Designs deeper modules and cleaner seams. |
| `tdd` | Guides red/green/refactor through public seams. |
| `bug-diagnosis` | Builds a tight repro loop before changing code. |
| `research` | Researches against primary sources and captures findings. |
| `handoff` | Creates a compact handoff for the next agent/session. |

## Release and evidence skills

| Skill | What it does |
|---|---|
| `project-profile` | Loads repo-specific workflow rules without hardcoding them into core. |
| `project-release` | Generic release orchestrator with migration/deprecation and rollback guidance; performance checks are conditional. |
| `release-checklist` | Produces project-aware release gates. |
| `frontend-release` | Verifies frontend builds, routes, i18n, chunks, and smoke checks. |
| `backend-release` | Verifies API/backend tests, migrations, queues, integrations, and endpoint smoke. |
| `deploy-evidence` | Collects concrete proof before saying a deploy/release is done. |
| `evidence-audit` | Audits reports, handoffs, and release notes for unsupported delivery claims. |
| `proof-runner` | Optionally runs explicit `Verify:` commands from checklists before claiming steps are done. |

## Integration and product skills

| Skill | What it does |
|---|---|
| `mcp-debugging` | Diagnoses MCP connector failures with live tool evidence. |
| `client-copy-review` | Reviews client-facing copy, bilingual consistency, and approval constraints. |
| `a11y-auditor` | Audits accessibility against WCAG 2.2. |
| `design-expert` | Documents design tokens and UI conventions. |
| `design-system-docs` | Audits Markdown/Storybook design system documentation. |
| `design-system-setup` | Runs the design documentation pipeline end-to-end. |

## Wiki skills

| Skill | What it does |
|---|---|
| `wiki-init` | Creates the project wiki vault. |
| `wiki-query` | Answers from the wiki index and pages. |
| `wiki-sync` | Updates wiki docs from repo diffs. |
| `wiki-forge` | Ingests source material into a connected Markdown wiki. |

---

[← Back to README](../README.md)
