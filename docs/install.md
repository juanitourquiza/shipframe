# Installing ShipFrame

The [README](../README.md#quickstart) has the 60-second path. This page covers every option.

## npm / npx

Node.js 18+ is already required, so npm is the quickest cross-platform path
(macOS, Linux, and Windows — natively or through WSL, see [Windows](#windows)):

```bash
npx shipframe install --claude      # or --codex, --opencode, --agents, --all
npx shipframe@latest upgrade        # later: refresh every recorded target
```

The npm CLI copies the package to `~/.local/share/shipframe/releases/<version>`
and points a stable `current` link at it, so installed skills keep working after
the npx cache is cleaned. `npm install -g shipframe` works too.

## Set up a project

```bash
cd ~/code/my-app
npx shipframe init --dry-run   # preview
npx shipframe init             # write .shipframe/profile.md
```

With Homebrew use `shipframe install init`; from a clone, `./install.sh init
--project-dir ~/code/my-app`. See [project profiles](project-profiles.md).

## Skills only, with the `skills` CLI

The open [`skills`](https://github.com/vercel-labs/skills) CLI can install
ShipFrame's skills into the many agents it supports (it needs a recent Node.js):

```bash
npx skills add juanitourquiza/shipframe --list            # see the skills
npx skills add juanitourquiza/shipframe --skill code-review
```

This installs skills only: no agents, hooks, routing block, or `shipframe
upgrade`. Use `shipframe install` for the full workflow.

## Windows

Two options:

- **Native (PowerShell or CMD).** Install [Git for Windows](https://git-scm.com/download/win)
  and Node.js 18+, then run `npx shipframe install --claude` (or `--codex`,
  `--opencode`, `--agents`) as on macOS/Linux. The npm CLI runs `install.sh`
  with Git Bash, found through `git.exe` on `PATH`, the default
  `Program Files\Git` / `%LocalAppData%\Programs\Git` locations, or
  `bash.exe` on `PATH`. Set `SHIPFRAME_BASH` to a `bash.exe` to override it.
  `C:\Windows\System32\bash.exe` (the WSL launcher) is never used, because it
  would install into the WSL filesystem. Files go under `%USERPROFILE%`
  (`.claude`, `.codex`, `.agents`, `.config\opencode`, `.local\share\shipframe`).
- **WSL.** Run ShipFrame inside your WSL distribution exactly as on Linux. Use
  this when your agents also run inside WSL.

What is linked and what is copied on native Windows:

| Path | Linked when | Otherwise |
|---|---|---|
| `.local\share\shipframe\releases\current` | always (directory junction; no admin or Developer Mode needed) | — |
| Skill folders (`.agents\skills`, `.codex\skills`, `.config\opencode\skills`) and the OpenCode prompt-router plugin | Windows symlinks are allowed (Developer Mode or admin) | copied, with a `.shipframe-copy` marker |
| Claude Code / OpenWork skills (`.claude\skills`) | — | always copied, as on every platform |

Copies do not follow upgrades on their own: `npx shipframe@latest upgrade` (or
`--repair --yes`) refreshes them, `doctor` counts them, and `uninstall` removes
only folders carrying the marker. Do not edit a copied skill in place; your edit
is replaced on the next upgrade.

## One-line install

```bash
curl -fsSL https://raw.githubusercontent.com/juanitourquiza/shipframe/main/install.sh | bash
```

The one-line installer checks out the latest stable release tag. Set
`SHIPFRAME_REF=main` (or a specific tag such as `v1.3.0`) to install another
revision.

## macOS with Homebrew

```bash
brew tap juanitourquiza/shipframe
brew install shipframe
shipframe install --codex
```

After `brew upgrade shipframe`, run `shipframe upgrade` so every installed
target follows the new version.

If your Homebrew version requires tap trust, run the exact trust command it
prints (for example, `brew trust --formula juanitourquiza/shipframe/shipframe`)
and then re-run `brew install shipframe`.

## Star ShipFrame

If ShipFrame saves you time, a star helps other teams find it:

```bash
shipframe star          # when installed via Homebrew
./install.sh --star     # local clone; uses your gh CLI login
```

The installer also asks once — interactive sessions only — after a successful
install. Skip it forever with `--no-star-ask` or `SHIPFRAME_NO_STAR_ASK=1`.
Non-interactive installs (such as `curl | bash`) print the link without
prompting. `--uninstall --purge` removes the once-per-machine marker together
with the rest of ShipFrame's state. ShipFrame never stars on your behalf
without an explicit yes.

## Hermes Agent

ShipFrame ships as a native Hermes plugin: a `plugin.yaml` manifest plus a
Python entrypoint that registers every skill in `skills/` as a namespaced,
read-only Hermes skill (`shipframe:<skill>`), without copying files into
`~/.hermes/skills`.

The catalog entry is merged (`plugin-catalog/shipframe.yaml`, reviewed v1.2.0),
so install the exact reviewed release from the Hermes catalog:

```bash
hermes plugins install shipframe
```

To install directly from this repository instead — for example, to test an
unreleased commit — use:

```bash
hermes plugins install juanitourquiza/shipframe
```

## MCP server (any MCP client)

Clients without skill or plugin support can use ShipFrame as an MCP server: point them at the stdio command `npx -y shipframe@latest mcp`. It is read-only and exposes the `route`, `list_skills` and `get_skill` tools, one prompt per skill, and the skills as resources. Per-client setup: [docs/mcp.md](mcp.md).

## Optional: concise agent responses with Caveman

ShipFrame keeps the base workflow focused on planning, verification, review, and
release evidence. If you also want shorter internal agent responses, install the
Caveman skill separately:

```bash
npx skills add JuliusBrussee/caveman
```

Caveman is opt-in and is not installed by the ShipFrame installer or Homebrew
formula. Activate it with `/caveman` when you want concise responses, and switch
back with `normal mode` for release evidence, customer copy, security work, or
any step where fuller wording is safer.

## Local clone

```bash
git clone https://github.com/juanitourquiza/shipframe ~/tools/shipframe
cd ~/tools/shipframe
./install.sh --codex
./install.sh --claude
./install.sh --opencode
./install.sh --codex --codex-agents
```

## Targets

```bash
./install.sh --claude     # Claude Code plugin + plugin-managed hooks
./install.sh --opencode   # OpenCode skills + converted agents
./install.sh --codex      # Codex CLI skills + global workflow block
./install.sh --codex --codex-agents  # additionally install native Codex roles (opt-in)
./install.sh --agents --project-dir ~/code/app  # AGENTS.md agents: Cursor, Gemini CLI, Copilot, ...
./install.sh --all        # all supported tools
```

`--agents` is described in [agents.md](agents.md).

## Upgrade and version

```bash
shipframe upgrade        # re-run install for every target recorded in install-state.json
shipframe --version      # print the installed version
./install.sh upgrade     # same, from a local clone or the one-line installer
```

`upgrade` covers every project where you ran `install --agents`, as long as its
`AGENTS.md` still has the ShipFrame block. Installs print a summary; add
`--verbose` to list every skill.

One-line installs refresh the cached checkout to the latest release tag first.
Homebrew and npm users upgrade the package (`brew upgrade shipframe`,
`npx shipframe@latest upgrade`) and the command re-links every target.

`shipframe doctor` tells you when npm has a newer release. The check is one
read-only request to the public npm registry (3-second limit, no identifiers);
it stays silent offline and is turned off with `SHIPFRAME_NO_UPDATE_CHECK=1`.

Other surfaces update on their own command:

| Installed with | Update |
|---|---|
| Claude Code plugin | `claude plugin marketplace update shipframe && claude plugin update shipframe@shipframe` |
| Hermes catalog | `hermes plugins update shipframe` (picks up a release once the catalog sha is bumped) |
| Herdr plugin | `herdr plugin update` |

## Diagnostics, repair, and uninstall

```bash
./install.sh --doctor --repo-only        # CI-safe repo checks only
./install.sh --doctor --all              # read-only local environment diagnostics
./install.sh --repair --codex --yes      # repair ShipFrame-owned Codex artifacts
./install.sh --uninstall --all --yes     # remove ShipFrame-owned installed artifacts
./install.sh --uninstall --all --yes --purge  # also remove ShipFrame cache/state
```

`--doctor` is always read-only. `--repair` and `--uninstall` are dry-run by
default and only apply changes with `--yes`. ShipFrame records install ownership
in `${XDG_STATE_HOME:-~/.local/state}/shipframe/install-state.json` so repair and
uninstall can distinguish ShipFrame-managed artifacts from user files.

When installed with Homebrew, use the `shipframe` wrapper:

```bash
shipframe install --claude
shipframe install --opencode
shipframe install --codex
shipframe install --all
```

| Tool | Skills | Orchestration |
|---|---|---|
| Claude Code | plugin marketplace / native skills | agents + hooks |
| OpenWork | shared skills in `~/.claude/skills` | OpenWork Library; no extra CLI |
| Codex CLI | Agent Skills via `/skills` | routing table in `~/.codex/AGENTS.md`; optional prompt fast-path hook in the curated plugin (user review/trust required) |
| OpenCode v2 | native skill discovery | converted agents; optional prompt fast-path plugin |

## Use ShipFrame from skills picker

ShipFrame supports each tool's native discovery model: Claude Code plugin
marketplaces, Codex Agent Skills via `/skills`, and OpenCode native skill
discovery. Install locally, use directly, and keep model/config choices
user-owned.

### Claude Code

```text
/plugin marketplace add juanitourquiza/shipframe
/plugin install shipframe
/reload-plugins
/shipframe:code-review
```

`shipframe install --claude` links the full skill catalog into Claude Code's
`~/.claude/skills/<name>` directory. The Claude plugin namespace remains
available separately.

Claude plugin skills are namespaced as `/shipframe:<skill>` to avoid collisions
with personal or project skills. Use `/help` or the custom commands view to
confirm a skill is listed after reload.

### Codex CLI

```bash
shipframe install --codex
# or: ./install.sh --codex
```

Then open Codex and run:

```text
/skills
$code-review
$plan-expert
```

Codex uses the open Agent Skills layout at `~/.agents/skills/<name>/SKILL.md`.
ShipFrame also writes compatibility symlinks to `~/.codex/skills` for existing
setups, and keeps the workflow block in `~/.codex/AGENTS.md`. To use the
fast path, install the curated ShipFrame plugin and review/trust its
`UserPromptSubmit` hook in Codex. Until trusted, the workflow block remains the
fallback.

The QA `small` classification reduces test depth only: it excludes public API,
authentication/secrets, migration, and CI changes, and never skips independent
final review. See [QA fast path](docs/qa-fast-path.md) for the bilingual policy
and contract-check commands.

### OpenWork

```bash
shipframe install --openwork
```

This installs managed physical skill folders in `~/.claude/skills/<name>` so
OpenWork's Library can index them (symlinks are not discovered there). Skills
are listed individually (for example, `code-review`), not as one item named
`shipframe`. Restart or refresh OpenWork after installing to rescan its Library.
No OpenWork CLI is required. Modified or unmanaged folders are preserved.


### Herdr local workflow plugin

ShipFrame also includes an optional Herdr plugin in `herdr-plugin/`. It keeps
Herdr as the workspace/pane surface and ShipFrame as the delivery process layer.
The plugin adds a **Start ShipFrame workflow** action that detects the active
repo, runs the read-only ShipFrame repo doctor when the active repo is this
ShipFrame checkout, and opens a pane with ShipFrame prompts for Codex, Claude
Code, or OpenCode. It never merges, deploys, or edits global configuration.

Install the Herdr integration separately:

```bash
herdr plugin install juanitourquiza/shipframe/herdr-plugin --yes
```

For local development of the plugin, link the subdirectory from a checkout:

```bash
herdr plugin link ./herdr-plugin
herdr plugin action list --plugin shipframe.workflow
herdr plugin action invoke shipframe.workflow.start-workflow
```

Homebrew does not install the Herdr plugin. `brew install shipframe` installs
the base ShipFrame toolkit and the `shipframe` wrapper; use the `herdr plugin install` command for the Herdr surface.

### ChatGPT/Codex curated plugin

The repository builds a ChatGPT/Codex plugin bundle with every skill in
`skills/`. It is skills-only: the OpenAI plugin directory rejects packages with
hooks, so the bundle carries no hooks, MCP servers, apps, or agents. Codex CLI
users who want the prompt fast-path hook install it with
`shipframe install --codex`. The live ChatGPT listing changes only when a new
bundle is uploaded and approved in the OpenAI plugin portal.
The shared local heuristic covers common English and Spanish prompts; its
`bypass` / `suggest` / `route` result is a best-effort nudge, never enforcement.

Open the public plugin here: https://chatgpt.com/plugins/plugins_6a88e6256bb48191a343d39dace5e05c

The GitHub repo and Homebrew installer remain the complete distribution for all
ShipFrame skills, project packs, templates, Claude Code hooks, and OpenCode
agents.

```bash
python3 scripts/build-openai-plugin.py
python3 ~/.codex/skills/.system/plugin-creator/scripts/validate_plugin.py dist/openai-plugin/shipframe
```

The generated upload artifact is `dist/openai-plugin/shipframe-openai-plugin.zip`.
Use `docs/openai-plugin-submission.md` for paste-ready listing copy, starter
prompts, positive/negative reviewer test cases, re-upload notes, and the manual
submission checklist.

### OpenCode

```bash
shipframe install --opencode
# or: ./install.sh --opencode
```

OpenCode discovers ShipFrame from `~/.config/opencode/skills/<name>/SKILL.md`
and loads skills on demand through its native `skill` tool. OpenCode can also
see compatible skills in `~/.agents/skills` and `~/.claude/skills`; install the
Codex target too when you want ShipFrame available through the shared
`~/.agents/skills` location.

Quick smoke checks:

```bash
./install.sh --doctor --all
ls ~/.agents/skills/code-review/SKILL.md
ls ~/.config/opencode/skills/code-review/SKILL.md
```

The installer links the optional OpenCode v2 prompt-router plugin at
`~/.config/opencode/plugins/shipframe-prompt-router`. OpenCode v2 auto-discovers
local plugins in this directory. ShipFrame does not edit your OpenCode config;
the environment doctor reports missing, invalid, or explicitly disabled plugin
states. To disable it, add a matching negative pattern to the `plugins` array
in `opencode.json`/`opencode.jsonc`:

```json
{"$schema":"https://opencode.ai/config.json","plugins":["-shipframe.prompt-router"]}
```

Restart OpenCode after changing plugin directives. Skills and converted agents
continue to work if the router is disabled. The plugin adds ephemeral system
context; it does not rewrite or persist the user's prompt. See the official
[OpenCode v2 plugin guide](https://opencode.ai/v2/docs/plugins) for discovery
and enable/disable behavior. Before uninstalling ShipFrame, remove any explicit
ShipFrame directive from your user-owned config; the installer does not edit it.

## Stable versions

Stable ShipFrame releases are tracked with git tags named `vX.Y.Z` (for example,
`v0.2.0`). The Homebrew formula uses these tags as immutable release sources.

## Installation scope

ShipFrame installs globally for the current macOS/Linux/Windows user, not inside the
project where you run the command:

- Claude Code: installs the `shipframe` plugin. Hooks are plugin-managed via
  `hooks/hooks.json`; legacy user-level ShipFrame hooks can be removed with
  `./install.sh --repair --claude --yes`.
- Codex CLI: links skills into `~/.agents/skills` for the current Agent
  Skills layout, also links compatibility copies into `~/.codex/skills`, and
  inserts the managed workflow block into `~/.codex/AGENTS.md`.
- OpenCode: links skills into `~/.config/opencode/skills`, writes converted
  agents into `~/.config/opencode/agents`, and links the optional v2 prompt
  router plugin. OpenCode v2 auto-discovers local plugins in this directory;
  user-owned `plugins` directives can explicitly disable it, and doctor reports
  its install/validity/disable state. OpenCode also discovers compatible skills
  from `~/.agents/skills` and `~/.claude/skills` if those locations are populated.
  Converted agents inherit the user's OpenCode model by default;
  pass `--opencode-model provider/model` only when an explicit override is
  needed. Third-party MCP servers and their tools remain host configuration;
  the converter does not install or translate Claude-specific MCP integrations.
  The generated independent reviewer allows only file reads, search, globs, and
  skill access; other tool permissions are denied. The orchestrator passes it the
  scoped diff and prior check evidence. Runtime enforcement still depends on the host.

Run `shipframe install ...` once per user/machine. Then add project-specific
rules inside each repository with `shipframe.profile.md`,
`.shipframe/profile.md`, or `.shipframe/project-profile.md` when a project needs
custom release, smoke-test, or team conventions.

## Optional persistent memory with Engram

ShipFrame works without a memory system, but Engram is recommended when you want
AI agents to remember prior decisions, bug fixes, conventions, and session
summaries across Claude Code, Codex CLI, and OpenCode.

ShipFrame only checks whether `engram` is available and prints setup guidance; it
does not install or configure Engram automatically.

```bash
brew install gentleman-programming/tap/engram
engram setup codex
engram setup opencode
claude plugin marketplace add Gentleman-Programming/engram && claude plugin install engram
```

Like ShipFrame, Engram is configured globally for the current user/agent. Project
specific behavior should still live in each repo's ShipFrame profile.

## Optional Git-backed project memory

ShipFrame can optionally initialize a small, project-local Markdown memory at
`.shipframe/memory/`. Use `project-memory-init` only when you choose to enable it.
The installer merely suggests the skill; it never creates files, writes consent,
or connects/publishes to GitHub. Setup consent is stored in the repository’s local
`.git/config` (shared by linked worktrees). Local curation does not authorize publication. GitHub publication
requires a separate review and confirmation and creates only a documentation-only
Draft PR; no automatic merge or default-branch push. Missing `gh` or auth leaves
the memory local and provides instructions. Public repositories receive an explicit
visibility warning before publication.

Engram remains independently recommended for cross-project/session memory, but is
optional. It is never synchronized with repository memory. The Git-backed option
works without Engram and does not change Claude Code, Codex CLI, or OpenCode’s
existing workflows unless a user opts into it.

---

[← Back to README](../README.md)
