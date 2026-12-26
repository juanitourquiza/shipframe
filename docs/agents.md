# ShipFrame for AGENTS.md-compatible agents

Many coding agents read a project-level `AGENTS.md` file and can open plain
Markdown skill files. `shipframe install --agents` targets them generically:

```bash
cd ~/code/my-app
shipframe install --agents          # Homebrew
npx shipframe install --agents      # npm, no global install
./install.sh --agents --project-dir ~/code/my-app   # local clone
```

It does two things:

1. Links every ShipFrame skill into `~/.agents/skills/<name>/SKILL.md` (the
   shared Agent Skills layout).
2. Adds a managed block (between `<!-- BEGIN shipframe … -->` and
   `<!-- END shipframe -->`) to `PROJECT_DIR/AGENTS.md` with the routing table and
   lifecycle rules. Your own `AGENTS.md` content is preserved.

Run it once in each project. `shipframe upgrade` then refreshes every recorded
project and target. Remove it with `shipframe uninstall --agents --yes` (from the project
directory, or with `--project-dir`).

## Host notes

ShipFrame's CI covers Claude Code, Codex CLI, and OpenCode end to end. The hosts
below use the generic `--agents` target; their AGENTS.md support is set by each
vendor and can change, so check your agent's documentation if the block is not
picked up.

| Agent | What to check |
|---|---|
| Cursor | Reads `AGENTS.md` at the project root. |
| GitHub Copilot (VS Code agent mode, coding agent) | Reads `AGENTS.md`; enable the "use AGENTS.md" setting if your VS Code build has it off. |
| Gemini CLI | Reads `GEMINI.md` by default. Add `"context": { "fileName": ["AGENTS.md", "GEMINI.md"] }` to `.gemini/settings.json`, or reference AGENTS.md from GEMINI.md. |
| Windsurf | Reads `AGENTS.md` alongside its own rules. |
| Cline / Roo Code | Reads `AGENTS.md` in recent versions; otherwise copy the block into `.clinerules`. |
| Amp, Zed, Goose, Kilo | Read `AGENTS.md` (or a configurable rules file pointing to it). |

## When the agent cannot read `~/.agents/skills`

Some agents only read files inside the open workspace. In that case copy the
skills a task needs into the project:

```bash
mkdir -p .agents/skills
cp -R ~/.agents/skills/plan-expert ~/.agents/skills/code-review .agents/skills/
```

The workflow block tells the agent to look in `.agents/skills/` too.

## Trackers

Work items can come from GitHub Issues (default), GitLab, Jira, Linear, ClickUp,
or a plain description. See [trackers.md](trackers.md).

---

[← Back to README](../README.md)
