# ShipFrame — AI Coding Workflows for Teams

<p align="center"><img src="https://raw.githubusercontent.com/juanitourquiza/shipframe/main/docs/assets/brand/shipframe-lockup-universal.svg" alt="ShipFrame — AI coding workflows for teams" width="340"></p>

<p align="center"><a href="#quickstart">Quickstart</a> · <a href="https://shipframe.hackeruna.com/?utm_source=github&utm_medium=readme&utm_campaign=hero#demo">30-second demo</a> · <a href="docs/skills.md">Skills</a> · <a href="docs/agents.md">Supported agents</a> · <a href="README.es.md">Español</a> · <a href="CHANGELOG.md">Changelog</a></p>
<p align="center"><a href="https://github.com/juanitourquiza/shipframe/stargazers"><img alt="GitHub stars" src="https://img.shields.io/github/stars/juanitourquiza/shipframe?style=social"></a> <a href="https://github.com/juanitourquiza/shipframe/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/juanitourquiza/shipframe/actions/workflows/ci.yml/badge.svg"></a> <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue"></a></p>

**AI agents write code fast. ShipFrame makes them ship it like a team:** plan
before coding, write the failing test first, review the diff independently, and
show release evidence before anyone says "done".

ShipFrame is a set of plain-Markdown skills, agent workflows, and installers for
**Claude Code, Codex CLI, OpenCode, and any AGENTS.md agent** (Cursor, Gemini
CLI, GitHub Copilot, Windsurf, Cline, …). It works with **GitHub Issues, GitLab,
Jira, Linear, ClickUp — or no tracker at all**. MIT-licensed, no telemetry.

```text
Refresh context → Discover → Plan → Test first → Implement → Review → Release evidence → PR/MR
```

<p align="center"><img src="https://raw.githubusercontent.com/juanitourquiza/shipframe/main/docs/assets/demo-codex-issue-1.gif" alt="Real run: npx shipframe install --agents, then Codex fixes issue #1 of shipframe-demo test-first and opens a draft PR with the test output as evidence" width="760"></p>
<p align="center"><sub>Real, unedited run (sped up 1.6×): ShipFrame + Codex fix <a href="https://github.com/juanitourquiza/shipframe-demo/issues/1">shipframe-demo#1</a> test-first and open <a href="https://github.com/juanitourquiza/shipframe-demo/pull/5">a draft PR with evidence</a>. Try it on the <a href="https://github.com/juanitourquiza/shipframe-demo">demo repo</a>.</sub></p>

## Quickstart

Pick your agent and run one command:

| Agent | Install |
|---|---|
| Claude Code | `/plugin install shipframe --marketplace juanitourquiza/shipframe` or `npx shipframe install --claude` |
| Codex CLI | `npx shipframe install --codex` |
| OpenCode | `npx shipframe install --opencode` |
| Cursor, Gemini CLI, Copilot, Windsurf, Cline, … | `npx shipframe install --agents` (run inside your project) |
| Hermes Agent | `hermes plugins install shipframe` ([details](docs/install.md#hermes-agent)) |
| Any MCP client (Claude Desktop, Cursor, VS Code, Windsurf, Zed, …) | `npx -y shipframe@latest mcp` as a stdio server ([setup](docs/mcp.md)) |

Prefer Homebrew or a one-liner?

```bash
brew tap juanitourquiza/shipframe && brew install shipframe && shipframe install --claude
# or
curl -fsSL https://raw.githubusercontent.com/juanitourquiza/shipframe/main/install.sh | bash
```

Then, inside a project, let ShipFrame learn its stack and rules:

```bash
npx shipframe init      # writes .shipframe/profile.md; --dry-run to preview
```

Requirements: macOS, Linux, or Windows (native via `npx` with Git for Windows,
or WSL), Node.js 18+, Git. Keep it
current with `shipframe upgrade`; check it with `shipframe doctor`. Every option
is in the [installation guide](docs/install.md).

## Try it

Open your agent in a repository and ask in plain language. No repo handy? Clone
[shipframe-demo](https://github.com/juanitourquiza/shipframe-demo): it has real open issues to practice on.

```text
Plan issue #42 and break it into subtasks.
Implement the login rate limit from the plan — tests first.
Review my changes before I open the PR.
We're releasing v2.3 today: what evidence do we still need?
```

ShipFrame routes each request to the right workflow. Explicit instructions
always win, and ordinary questions are answered directly.

| You ask for… | ShipFrame runs |
|---|---|
| A new feature | `feature-discovery` → `plan-expert` (spec and ordered subtasks) |
| A scoped task or ticket | `plan-expert` → `tdd` → `implement-task` → `code-review` → `create-pr` |
| A bug fix | `bug-diagnosis` (reproduce first) → `tdd` → `implement-task` → `code-review` |
| A release | `project-profile` → `project-release` → `deploy-evidence` |
| A review, audit, or research | `code-review`, `security-review`, `a11y-auditor`, `research`, … |

The full routing table for all 23 intents is in [docs/workflows.md](docs/workflows.md).

## How it fits together

<p align="center"><img src="https://raw.githubusercontent.com/juanitourquiza/shipframe/main/docs/assets/how-it-works-light.svg" alt="How ShipFrame fits together: a prompt-router hook sends questions to a direct answer and real work to the orchestrator, which loads project context; a write-guard hook asks for approval if the orchestrator edits directly; plan, tests-first and implementation agents build the change; an independent reviewer approves or blocks it; proof-runner and deploy-evidence collect real output; the result is a draft PR with evidence." width="860"></p>

- **Entry:** a prompt hook classifies each message. Questions get a direct answer; real work goes to the orchestrator.
- **Orchestration:** the orchestrator loads project context (WIKI.md, AGENTS.md, profile) and routes one of 23 intents. If the orchestrator tries to edit files itself, a write-guard hook asks for your approval, so changes go through the specialist agents.
- **Build:** plan → failing tests first → the smallest implementation that makes them pass.
- **Quality:** an independent reviewer approves or blocks the diff; `proof-runner` and `deploy-evidence` require real command output.
- **Delivery:** a draft PR/MR with the evidence attached.

## What you get

- **44 skills** for planning, TDD, implementation, review, security, accessibility,
  release evidence, wikis, and handoffs — [catalog](docs/skills.md).
- **Agents** for orchestration, QA, independent review, and bug fixing, with
  native subagent support where the host has it.
- **Tracker-agnostic tickets**: GitHub Issues by default, plus GitLab, Jira,
  Linear, and ClickUp — [how trackers are resolved](docs/trackers.md).
- **Project profiles and 21 technology packs** (Next.js, Django, Rails, Spring
  Boot, .NET, Go, Rust, Terraform, …) for stack-aware review and release checks —
  [packs](docs/project-packs.md), [profiles](docs/project-profiles.md).
- **Opt-in AI PR/MR reviewer** for GitHub Actions and GitLab CI —
  [setup](docs/pr-review.md).
- **Optional memory**: Git-backed project memory and Engram integration —
  [install guide](docs/install.md#optional-git-backed-project-memory).

## Why ShipFrame

| Without a workflow | With ShipFrame |
|---|---|
| The agent starts editing before the task is understood. | Discovery and a written plan come first. |
| "Tests pass" is claimed, not shown. | `proof-runner` and `deploy-evidence` require real command output. |
| The same agent writes and approves its own code. | An independent reviewer inspects the diff. |
| Every repo needs its own prompt collection. | One generic core plus opt-in profiles and packs. |

## Documentation

- [Installation, targets, diagnostics, and uninstall](docs/install.md)
- [AGENTS.md-compatible agents](docs/agents.md)
- [Skills catalog](docs/skills.md) · [Workflows and routing](docs/workflows.md) · [Prompt router evals](docs/evals.md)
- [Task trackers](docs/trackers.md) · [Project profiles](docs/project-profiles.md) · [Technology packs](docs/project-packs.md)
- [AI PR/MR reviewer](docs/pr-review.md)
- [Brand and logo](docs/brand.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)
- [Documentación en español](README.es.md) · [Website](https://shipframe.hackeruna.com/?utm_source=github&utm_medium=readme&utm_campaign=docs)

If ShipFrame saves you time, `shipframe star` (or the button above) helps other
teams find it.

## Attribution

ShipFrame started from `Axis-Human/dev-workflow-plugin` and includes/adapts engineering workflow ideas and selected MIT-licensed skills from `mattpocock/skills`.

- Axis Human Dev Workflow Plugin: https://github.com/Axis-Human/dev-workflow-plugin
- Matt Pocock Skills: https://github.com/mattpocock/skills

See `THIRD_PARTY_NOTICES.md` for upstream attribution and third-party license details.

## License

ShipFrame is released under the MIT License. See [`LICENSE`](LICENSE).

Third-party material remains subject to its original notices and terms; see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
