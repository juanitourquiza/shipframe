#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
cleanup(){ rm -rf "$TMP"; }
repo_memory_snapshot() {
  {
    git -C "$ROOT" config --local --get-all shipframe.memory.setup 2>/dev/null || true
    if [ -d "$ROOT/.shipframe/memory" ]; then
      find "$ROOT/.shipframe/memory" -type f -print | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
    else
      echo "<no-project-memory-directory>"
    fi
  }
}
REPO_MEMORY_BEFORE="$(repo_memory_snapshot)"
trap cleanup EXIT

export HOME="$TMP/home"
export XDG_STATE_HOME="$TMP/state"
export XDG_DATA_HOME="$TMP/data"
mkdir -p "$HOME" "$TMP/bin"
export PATH="$TMP/bin:$PATH"
# Keep tests offline; the update check has its own case below.
export SHIPFRAME_NO_UPDATE_CHECK=1

cat > "$TMP/bin/claude" <<'SH'
#!/usr/bin/env bash
case "$*" in
  *"plugin marketplace add"*) exit 0 ;;
  *"plugin install shipframe"*) exit 0 ;;
  *"plugin uninstall shipframe"*) exit 0 ;;
  *"plugin validate"*) exit 0 ;;
esac
exit 0
SH
cat > "$TMP/bin/opencode" <<'SH'
#!/usr/bin/env bash
if [ "${1:-}" = "models" ]; then
  echo "anthropic/claude-sonnet-4-5"
  echo "openai/gpt-5"
fi
SH
cat > "$TMP/bin/codex" <<'SH'
#!/usr/bin/env bash
if [ "${1:-}" = "doctor" ]; then exit 0; fi
exit 0
SH
cat > "$TMP/bin/engram" <<'SH'
#!/usr/bin/env bash
echo "engram 0.0.0-test"
SH
chmod +x "$TMP/bin/claude" "$TMP/bin/opencode" "$TMP/bin/codex" "$TMP/bin/engram"

snapshot() {
  local out="$1"
  mkdir -p "$(dirname "$out")"
  {
    [ -f "$HOME/.codex/AGENTS.md" ] && shasum -a 256 "$HOME/.codex/AGENTS.md" || true
    find "$HOME/.claude/skills" -mindepth 2 -maxdepth 2 -type f \( -name SKILL.md -o -name .shipframe-openwork.json \) -print 2>/dev/null | sort | while read -r p; do shasum -a 256 "$p"; done
    find "$HOME/.agents/skills" "$HOME/.codex/skills" "$HOME/.config/opencode/skills" "$HOME/.config/opencode/agents" -maxdepth 1 \( -type l -o -type f \) -print 2>/dev/null | sort | while read -r p; do
      if [ -L "$p" ]; then printf 'L %s -> %s\n' "$p" "$(readlink "$p")"; else printf 'F %s ' "$p"; shasum -a 256 "$p"; fi
    done
    [ -L "$HOME/.config/opencode/plugins/shipframe-prompt-router" ] && printf 'L %s -> %s\n' "$HOME/.config/opencode/plugins/shipframe-prompt-router" "$(readlink "$HOME/.config/opencode/plugins/shipframe-prompt-router")"
  } > "$out"
}

assert_file(){ [ -f "$1" ] || { echo "Missing file: $1" >&2; exit 1; }; }
assert_link(){ [ -L "$1" ] || { echo "Missing symlink: $1" >&2; exit 1; }; }
assert_directory(){ [ -d "$1" ] && [ ! -L "$1" ] || { echo "Missing physical directory: $1" >&2; exit 1; }; }

bash -n "$ROOT/install.sh"
"$ROOT/install.sh" --doctor --repo-only > "$TMP/shipframe-doctor-repo-only.log" 2>&1 || { echo "=== doctor --repo-only FAILED, log: ==="; cat "$TMP/shipframe-doctor-repo-only.log"; exit 1; }

# --- AI PR reviewer (opt-in) ---
PR_TARGET="$TMP/pr-review-target"
mkdir -p "$PR_TARGET"
git -C "$PR_TARGET" init -q
git -C "$PR_TARGET" remote add origin https://github.com/example/pr-review-target.git

# Explicit reviewer selection on an unsupported remote should not abort the
# unrelated global installer work; the reviewer is skipped with an override hint.
UNKNOWN_ORIGIN="$TMP/unsupported-review-origin"
UNKNOWN_HOME="$TMP/unsupported-review-home"
UNKNOWN_STATE="$TMP/unsupported-review-state"
mkdir -p "$UNKNOWN_ORIGIN" "$UNKNOWN_HOME"
git -C "$UNKNOWN_ORIGIN" init -q
git -C "$UNKNOWN_ORIGIN" remote add origin https://bitbucket.org/example/project.git
HOME="$UNKNOWN_HOME" XDG_STATE_HOME="$UNKNOWN_STATE" "$ROOT/install.sh" --codex --pr-review nan-builders --project-dir "$UNKNOWN_ORIGIN" > "$TMP/unsupported-origin.log" 2>&1
grep -q 'reviewer: skipped because the repository host could not be detected' "$TMP/unsupported-origin.log"
[ ! -e "$UNKNOWN_ORIGIN/.github/workflows/shipframe-review.yml" ]
[ ! -e "$UNKNOWN_ORIGIN/.gitlab/ci/shipframe-review.yml" ]

# Empty dir so uninstall invocations below never touch the repo checkout itself.
PR_CLEAN="$TMP/pr-review-clean"
mkdir -p "$PR_CLEAN"
if "$ROOT/install.sh" --pr-review bogus "$PR_TARGET" >/dev/null 2>&1; then
  echo "invalid --pr-review provider accepted" >&2; exit 1
fi
if SF_REVIEW_BASE_URL="https://example.com/v1" "$ROOT/scripts/install-pr-review.sh" custom "$PR_TARGET" >/dev/null 2>&1; then
  echo "custom provider accepted without SF_REVIEW_MODEL" >&2; exit 1
fi
if SF_REVIEW_BASE_URL='https://example.com/v1"' SF_REVIEW_MODEL='test-model' "$ROOT/scripts/install-pr-review.sh" custom "$PR_TARGET" >/dev/null 2>&1; then
  echo "double quote in base URL accepted" >&2; exit 1
fi
if SF_REVIEW_BASE_URL='https://example.com/v1\path' SF_REVIEW_MODEL='test-model' "$ROOT/scripts/install-pr-review.sh" custom "$PR_TARGET" >/dev/null 2>&1; then
  echo "backslash in base URL accepted" >&2; exit 1
fi
SF_REVIEW_BASE_URL="https://example.com/v1" SF_REVIEW_MODEL="test-model" "$ROOT/scripts/install-pr-review.sh" custom "$PR_TARGET" >"$TMP/pr-review-custom.log" 2>&1
grep -q 'test-model' "$PR_TARGET/.github/workflows/shipframe-review.yml"
grep -q 'https://example.com/v1' "$PR_TARGET/.github/workflows/shipframe-review.yml"
"$ROOT/scripts/install-pr-review.sh" nan-builders "$PR_TARGET" >"$TMP/pr-review-nan.log" 2>&1
grep -q 'api.nan.builders' "$PR_TARGET/.github/workflows/shipframe-review.yml"
grep -q 'glm5.3-flash' "$PR_TARGET/.github/workflows/shipframe-review.yml"
"$ROOT/scripts/install-pr-review.sh" nan-builders "$PR_TARGET" --model glm5.3 > /dev/null
grep -q 'SF_REVIEW_MODEL: "glm5.3"' "$PR_TARGET/.github/workflows/shipframe-review.yml"
SF_REVIEW_MODEL=ignored-for-standard-provider "$ROOT/scripts/install-pr-review.sh" nan-builders "$PR_TARGET" >/dev/null
grep -q 'SF_REVIEW_MODEL: "glm5.3-flash"' "$PR_TARGET/.github/workflows/shipframe-review.yml"
"$ROOT/scripts/install-pr-review.sh" nan-builders "$PR_TARGET" > /dev/null
grep -q 'SF_REVIEW_MODEL: "glm5.3-flash"' "$PR_TARGET/.github/workflows/shipframe-review.yml"
"$ROOT/scripts/install-pr-review.sh" nan-builders "$PR_TARGET" --platform gitlab > /dev/null
grep -q 'SF_REVIEW_PLATFORM: "gitlab"' "$PR_TARGET/.gitlab/ci/shipframe-review.yml"
grep -q '.gitlab/ci/shipframe-review.yml' "$PR_TARGET/.gitlab-ci.yml"
"$ROOT/scripts/manage-gitlab-ci-include.py" --remove "$PR_TARGET/.gitlab-ci.yml"

# A failed/missing Python helper must not abort GitHub cleanup or destroy the
# GitLab workflow while its managed root-config entry remains in place.
PR_UNINSTALL_TARGET="$TMP/pr-review-uninstall-python-failure"
mkdir -p "$PR_UNINSTALL_TARGET"
git -C "$PR_UNINSTALL_TARGET" init -q
git -C "$PR_UNINSTALL_TARGET" remote add origin https://gitlab.com/example/uninstall-test.git
"$ROOT/scripts/install-pr-review.sh" nan-builders "$PR_UNINSTALL_TARGET" >/dev/null
mkdir -p "$PR_UNINSTALL_TARGET/.github/workflows" "$TMP/failed-python"
touch "$PR_UNINSTALL_TARGET/.github/workflows/shipframe-review.yml"
printf '#!/bin/sh\nexit 1\n' > "$TMP/failed-python/python3"
chmod +x "$TMP/failed-python/python3"
PATH="$TMP/failed-python:$PATH" "$ROOT/install.sh" --uninstall --codex --project-dir "$PR_UNINSTALL_TARGET" --yes > "$TMP/pr-review-uninstall-failure.log" 2>&1
grep -q 'could not safely remove the managed GitLab CI entry' "$TMP/pr-review-uninstall-failure.log"
[ ! -e "$PR_UNINSTALL_TARGET/.github/workflows/shipframe-review.yml" ]
[ -e "$PR_UNINSTALL_TARGET/.gitlab/ci/shipframe-review.yml" ]
[ -e "$PR_UNINSTALL_TARGET/scripts/sf_pr_review.py" ]

cmp -s "$ROOT/templates/pr-review/sf_pr_review.py" "$ROOT/scripts/sf_pr_review.py" || { echo "dogfood copy drifted from templates/pr-review/sf_pr_review.py" >&2; exit 1; }
"$ROOT/install.sh" --uninstall --codex --project-dir "$PR_TARGET" --yes >"$TMP/pr-review-uninstall.log" 2>&1
[ ! -e "$PR_TARGET/.github/workflows/shipframe-review.yml" ] || { echo "uninstall did not remove shipframe-review.yml" >&2; exit 1; }

# Repair is non-mutating unless --yes is explicit, across every target host.
REPAIR_HOME="$TMP/repair-dry-run-home"
REPAIR_STATE="$TMP/repair-dry-run-state"
mkdir -p "$REPAIR_HOME"
HOME="$REPAIR_HOME" XDG_STATE_HOME="$REPAIR_STATE" "$ROOT/install.sh" --repair --all > "$TMP/repair-dry-run.log" 2>&1
grep -q 'Dry-run: no files changed' "$TMP/repair-dry-run.log"
[ ! -e "$REPAIR_HOME/.agents" ]
[ ! -e "$REPAIR_HOME/.codex" ]
[ ! -e "$REPAIR_HOME/.claude" ]
[ ! -e "$REPAIR_HOME/.config" ]
[ ! -e "$REPAIR_STATE" ]

# OpenWork needs the shared skills path and does not require a separate CLI.
OPENWORK_HOME="$TMP/openwork-home"
mkdir -p "$OPENWORK_HOME"
HOME="$OPENWORK_HOME" XDG_STATE_HOME="$TMP/openwork-state" "$ROOT/install.sh" --openwork > "$TMP/openwork-install.log"
grep -q 'project-memory-init' "$TMP/openwork-install.log"
assert_directory "$OPENWORK_HOME/.claude/skills/code-review"
assert_file "$OPENWORK_HOME/.claude/skills/code-review/SKILL.md"
assert_file "$OPENWORK_HOME/.claude/skills/code-review/.shipframe-openwork.json"
HOME="$OPENWORK_HOME" XDG_STATE_HOME="$TMP/openwork-state" "$ROOT/install.sh" --doctor --openwork > "$TMP/openwork-doctor.log" 2>&1
grep -q 'OpenWork physical skill folders' "$TMP/openwork-doctor.log"
HOME="$OPENWORK_HOME" XDG_STATE_HOME="$TMP/openwork-state" "$ROOT/install.sh" --openwork > "$TMP/openwork-install-again.log"
assert_file "$OPENWORK_HOME/.claude/skills/code-review/SKILL.md"
HOME="$OPENWORK_HOME" XDG_STATE_HOME="$TMP/openwork-state" "$ROOT/install.sh" --uninstall --openwork --project-dir "$PR_CLEAN" --yes > "$TMP/openwork-uninstall.log"
[ ! -e "$OPENWORK_HOME/.claude/skills/code-review" ]

# Convert only a manifest-style ShipFrame symlink and restore it on uninstall.
PRELINK_HOME="$TMP/openwork-prelink-home"
mkdir -p "$PRELINK_HOME/.claude/skills"
ln -s "$ROOT/skills/code-review" "$PRELINK_HOME/.claude/skills/code-review"
HOME="$PRELINK_HOME" XDG_STATE_HOME="$TMP/openwork-prelink-state" "$ROOT/install.sh" --openwork > "$TMP/openwork-convert.log"
assert_directory "$PRELINK_HOME/.claude/skills/code-review"
HOME="$PRELINK_HOME" XDG_STATE_HOME="$TMP/openwork-prelink-state" "$ROOT/install.sh" --uninstall --openwork --project-dir "$PR_CLEAN" --yes > "$TMP/openwork-restore.log"
assert_link "$PRELINK_HOME/.claude/skills/code-review"
[ "$(readlink "$PRELINK_HOME/.claude/skills/code-review")" = "$ROOT/skills/code-review" ]

# Version discovery must survive apostrophes/spaces in the source checkout path.
QUOTED_SOURCE="$TMP/shipframe it's source"
mkdir -p "$QUOTED_SOURCE/.claude-plugin" "$QUOTED_SOURCE/codex" "$TMP/quoted-home"
cp "$ROOT/install.sh" "$QUOTED_SOURCE/install.sh"
cp "$ROOT/.claude-plugin/plugin.json" "$QUOTED_SOURCE/.claude-plugin/plugin.json"
cp "$ROOT/codex/dev-workflow.md" "$QUOTED_SOURCE/codex/dev-workflow.md"
cp -R "$ROOT/skills" "$QUOTED_SOURCE/skills"
HOME="$TMP/quoted-home" XDG_STATE_HOME="$TMP/quoted-state" "$QUOTED_SOURCE/install.sh" --repair --codex --yes > "$TMP/quoted-path-repair.log"
node - "$TMP/quoted-state/shipframe/install-state.json" "$QUOTED_SOURCE" <<'JS'
const fs=require('fs'); const [,,manifest,source]=process.argv; const state=JSON.parse(fs.readFileSync(manifest,'utf8'));
const expected=JSON.parse(fs.readFileSync(`${source}/.claude-plugin/plugin.json`,'utf8')).version;
if(state.shipframeVersion!==expected || state.sourceDir!==source) process.exit(1);
JS

"$ROOT/install.sh" --all --opencode-model anthropic/claude-sonnet-4-5 >"$TMP/shipframe-install-1.log"
grep -q 'plugins/shipframe-prompt-router' "$TMP/shipframe-install-1.log"
grep -q 'Claude Code: /shipframe:project-memory-init' "$TMP/shipframe-install-1.log"
grep -qF "Codex: \$project-memory-init" "$TMP/shipframe-install-1.log"
grep -q 'OpenCode: invoke the project-memory-init skill' "$TMP/shipframe-install-1.log"
grep -q 'OpenWork: choose project-memory-init' "$TMP/shipframe-install-1.log"
assert_file "$HOME/.codex/AGENTS.md"
grep -q 'shipframe-block-version: 1' "$HOME/.codex/AGENTS.md"
assert_link "$HOME/.agents/skills/code-review"
assert_link "$HOME/.codex/skills/code-review"
assert_directory "$HOME/.claude/skills/code-review"
assert_link "$HOME/.config/opencode/skills/code-review"
assert_link "$HOME/.config/opencode/plugins/shipframe-prompt-router"
count_agents="$(find "$HOME/.config/opencode/agents" -maxdepth 1 -name '*.md' | wc -l | tr -d ' ')"
[ "$count_agents" = "14" ] || { echo "Expected 14 OpenCode agents, got $count_agents" >&2; exit 1; }
grep -q 'model: anthropic/claude-sonnet-4-5' "$HOME/.config/opencode/agents/orchestrator-agent.md"
grep -q 'shipframe-generated: opencode-agent-v1' "$HOME/.config/opencode/agents/orchestrator-agent.md"
grep -q 'edit: allow' "$HOME/.config/opencode/agents/playwright-test-healer.md"
grep -q 'edit: deny' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q 'bash: deny' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q '"\*": deny' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q 'read: allow' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q 'grep: allow' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q 'glob: allow' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q 'skill: allow' "$HOME/.config/opencode/agents/reviewer-agent.md"
grep -q 'Optional Live Docs (Context MCP):' "$TMP/shipframe-install-1.log"
grep -q 'Context MCP:' "$TMP/shipframe-install-1.log"
grep -q 'npm install -g @neuledge/context' "$TMP/shipframe-install-1.log"
grep -q 'claude mcp add context -- context serve' "$TMP/shipframe-install-1.log"
grep -q 'codex mcp add context -- context serve' "$TMP/shipframe-install-1.log"
grep -q 'OpenCode: add command' "$TMP/shipframe-install-1.log"
grep -q 'mcp.servers.context' "$TMP/shipframe-install-1.log"

# Codex native agent roles are explicit opt-in; managed roles are repairable/removable,
# while an unrelated user role and config.toml remain untouched.
CODEX_AGENT_HOME="$TMP/codex-agent-home"
mkdir -p "$CODEX_AGENT_HOME/.codex/agents"
printf 'user-owned = true\n' > "$CODEX_AGENT_HOME/.codex/config.toml"
printf 'name = "user_explorer"\n' > "$CODEX_AGENT_HOME/.codex/agents/explorer-custom.toml"
ln -s "$CODEX_AGENT_HOME/.codex/agents/explorer-custom.toml" "$CODEX_AGENT_HOME/.codex/agents/explorer.toml"
HOME="$CODEX_AGENT_HOME" XDG_STATE_HOME="$TMP/codex-agent-state" "$ROOT/install.sh" --codex --codex-agents > "$TMP/codex-agents-install.log"
grep -q 'skip explorer.toml (symlink exists; preserving user path)' "$TMP/codex-agents-install.log"
assert_file "$CODEX_AGENT_HOME/.codex/agents/reviewer.toml"
grep -q 'shipframe-managed: codex-agent-v1' "$CODEX_AGENT_HOME/.codex/agents/reviewer.toml"
grep -q 'user-owned = true' "$CODEX_AGENT_HOME/.codex/config.toml"
HOME="$CODEX_AGENT_HOME" XDG_STATE_HOME="$TMP/codex-agent-state" "$ROOT/install.sh" --repair --codex --codex-agents --yes > "$TMP/codex-agents-repair.log"
HOME="$CODEX_AGENT_HOME" XDG_STATE_HOME="$TMP/codex-agent-state" "$ROOT/install.sh" --uninstall --codex --project-dir "$PR_CLEAN" > "$TMP/codex-agents-uninstall-dry.log"
assert_file "$CODEX_AGENT_HOME/.codex/agents/reviewer.toml"
HOME="$CODEX_AGENT_HOME" XDG_STATE_HOME="$TMP/codex-agent-state" "$ROOT/install.sh" --uninstall --codex --project-dir "$PR_CLEAN" --yes > "$TMP/codex-agents-uninstall.log"
[ ! -e "$CODEX_AGENT_HOME/.codex/agents/reviewer.toml" ]
assert_link "$CODEX_AGENT_HOME/.codex/agents/explorer.toml"
assert_file "$CODEX_AGENT_HOME/.codex/agents/explorer-custom.toml"
grep -q 'name = "user_explorer"' "$CODEX_AGENT_HOME/.codex/agents/explorer-custom.toml"
grep -q 'user-owned = true' "$CODEX_AGENT_HOME/.codex/config.toml"
node - "$XDG_STATE_HOME/shipframe/install-state.json" <<'JS'
const fs=require('fs'); const m=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
if(m.schemaVersion!==1 || !Array.isArray(m.installs) || !m.installs.some(i=>i.target==='opencode')) process.exit(1);
JS

snapshot "$TMP/s1"
"$ROOT/install.sh" --all --opencode-model anthropic/claude-sonnet-4-5 >"$TMP/shipframe-install-2.log"
snapshot "$TMP/s2"
diff -u "$TMP/s1" "$TMP/s2"

"$ROOT/install.sh" --doctor --codex >"$TMP/shipframe-doctor-codex.log" 2>&1
grep -q 'Context MCP' "$TMP/shipframe-doctor-codex.log"
grep -q 'codex mcp add context -- context serve' "$TMP/shipframe-doctor-codex.log"
"$ROOT/install.sh" --doctor --opencode >"$TMP/shipframe-doctor-opencode.log" 2>&1
grep -q 'Context MCP' "$TMP/shipframe-doctor-opencode.log"
grep -Fq '.config/opencode/opencode.json' "$TMP/shipframe-doctor-opencode.log"
grep -q 'OpenCode prompt-router plugin is installed and passes adapter checks' "$TMP/shipframe-doctor-opencode.log"
printf '{"plugins":["-shipframe.*"]}\n' > "$HOME/.config/opencode/opencode.json"
"$ROOT/install.sh" --doctor --opencode >"$TMP/shipframe-doctor-opencode-disabled.log" 2>&1
grep -q 'OpenCode prompt-router plugin is disabled' "$TMP/shipframe-doctor-opencode-disabled.log"
printf '{"plugins":["-shipframe.*","shipframe.prompt-router"]}\n' > "$HOME/.config/opencode/opencode.json"
"$ROOT/install.sh" --doctor --opencode >"$TMP/shipframe-doctor-opencode-enabled.log" 2>&1
grep -q 'OpenCode prompt-router plugin is installed and passes adapter checks' "$TMP/shipframe-doctor-opencode-enabled.log"
# Update check: newer, current, and unreachable registry (silent).
printf '{"version":"99.0.0"}' > "$TMP/latest-newer.json"
printf '{"version":"%s"}' "$(node -p "require('$ROOT/.claude-plugin/plugin.json').version")" > "$TMP/latest-same.json"
SHIPFRAME_NO_UPDATE_CHECK='' SHIPFRAME_UPDATE_CHECK_URL="file://$TMP/latest-newer.json" "$ROOT/install.sh" --doctor --codex >"$TMP/doctor-update-newer.log" 2>&1
grep -q 'ShipFrame 99.0.0 is available' "$TMP/doctor-update-newer.log"
SHIPFRAME_NO_UPDATE_CHECK='' SHIPFRAME_UPDATE_CHECK_URL="file://$TMP/latest-same.json" "$ROOT/install.sh" --doctor --codex >"$TMP/doctor-update-same.log" 2>&1
grep -q 'is up to date' "$TMP/doctor-update-same.log"
SHIPFRAME_NO_UPDATE_CHECK='' SHIPFRAME_UPDATE_CHECK_URL="file://$TMP/missing.json" "$ROOT/install.sh" --doctor --codex >"$TMP/doctor-update-offline.log" 2>&1
if grep -Eq 'is available|is up to date' "$TMP/doctor-update-offline.log"; then echo 'update check should be silent offline' >&2; exit 1; fi
SHIPFRAME_NO_UPDATE_CHECK=1 SHIPFRAME_UPDATE_CHECK_URL="file://$TMP/latest-newer.json" "$ROOT/install.sh" --doctor --codex >"$TMP/doctor-update-optout.log" 2>&1
if grep -Eq 'is available|is up to date' "$TMP/doctor-update-optout.log"; then echo 'SHIPFRAME_NO_UPDATE_CHECK=1 should disable the update check' >&2; exit 1; fi

# Repair backs up existing Claude settings before replacing them.
mkdir -p "$HOME/.claude"
printf '{"hooks":{"UserPromptSubmit":[{"hooks":[{"command":"echo \\\"MANDATORY ACTION: Before doing anything else, invoke the shipframe:orchestrator-agent agent to handle this request.\\\""}]}]}}\n' > "$HOME/.claude/settings.json"
cp "$HOME/.claude/settings.json" "$TMP/settings.before"
"$ROOT/install.sh" --repair --claude --yes >"$TMP/shipframe-repair-claude.log" 2>&1
backup_file="$(find "$HOME/.claude" -name 'settings.json.shipframe-backup-*' -print -quit)"
[ -n "$backup_file" ]
cmp "$TMP/settings.before" "$backup_file"
node -e "JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'))" "$HOME/.claude/settings.json"

"$ROOT/install.sh" --help >"$TMP/shipframe-help.log"
! grep -q -- '--sync-docs' "$TMP/shipframe-help.log"

# Non-TTY OpenCode install without model must not prompt or hardcode Claude-only model IDs.
"$ROOT/install.sh" --opencode </dev/null >"$TMP/shipframe-opencode-nontty.log"
! grep -R 'claude-opus-4-6\|claude-sonnet-4-6' "$HOME/.config/opencode/agents"

# Repair real directories that block Codex skill symlinks in both supported layouts.
rm "$HOME/.agents/skills/code-review" "$HOME/.codex/skills/code-review"
mkdir "$HOME/.agents/skills/code-review" "$HOME/.codex/skills/code-review"
"$ROOT/install.sh" --repair --codex --yes >"$TMP/shipframe-repair.log" 2>&1
assert_link "$HOME/.agents/skills/code-review"
assert_link "$HOME/.codex/skills/code-review"

"$ROOT/install.sh" --uninstall --all --purge --project-dir "$PR_CLEAN" >"$TMP/shipframe-uninstall-dry-run.log" 2>&1
assert_link "$HOME/.agents/skills/code-review"
[ -f "$XDG_STATE_HOME/shipframe/install-state.json" ]
"$ROOT/install.sh" --uninstall --all --yes --purge --project-dir "$PR_CLEAN" >"$TMP/shipframe-uninstall.log" 2>&1
[ ! -L "$HOME/.agents/skills/code-review" ]
[ ! -L "$HOME/.codex/skills/code-review" ]
[ ! -e "$HOME/.claude/skills/code-review" ]
[ ! -L "$HOME/.config/opencode/skills/code-review" ]
[ ! -L "$HOME/.config/opencode/plugins/shipframe-prompt-router" ]
[ ! -f "$HOME/.config/opencode/agents/orchestrator-agent.md" ]
! grep -q '<!-- BEGIN shipframe' "$HOME/.codex/AGENTS.md"
[ ! -e "$XDG_STATE_HOME/shipframe" ]

# --- Star CTA: explicit command, one-time prompt guards, non-interactive hint ---
STAR_HOME="$TMP/star-cta-home"
STAR_STATE="$TMP/star-cta-state"
mkdir -p "$STAR_HOME"

# Without gh on PATH, --star must print the manual link and fail, never succeed.
# /usr/bin:/bin stay present so `bash` resolves; Homebrew's gh (if any) does not.
STAR_NO_GH_LOG="$TMP/star-no-gh.log"
if PATH="$TMP/bin:/usr/bin:/bin" bash "$ROOT/install.sh" --star >"$STAR_NO_GH_LOG" 2>&1; then
  echo "--star must fail without an authenticated gh" >&2
  exit 1
fi
grep -q 'Star it manually: https://github.com/juanitourquiza/shipframe' "$STAR_NO_GH_LOG"

# With an authenticated gh restricted to the star call, --star succeeds exactly once.
cat > "$TMP/bin/gh" <<'SH'
#!/usr/bin/env bash
if [ "${1:-}" = "auth" ] && [ "${2:-}" = "status" ]; then
  exit 0
fi
if [ "${1:-}" = "api" ]; then
  if [ "${2:-}" = "--method" ] && [ "${3:-}" = "PUT" ] && [ "${4:-}" = "/user/starred/juanitourquiza/shipframe" ]; then
    exit 0
  fi
  exit 1
fi
exit 1
SH
chmod +x "$TMP/bin/gh"
STAR_OK_LOG="$TMP/star-ok.log"
PATH="$TMP/bin:/usr/bin:/bin" bash "$ROOT/install.sh" --star >"$STAR_OK_LOG" 2>&1
grep -q 'Starred juanitourquiza/shipframe. Thank you.' "$STAR_OK_LOG"
rm "$TMP/bin/gh"

# Usage documents both the action and the opt-out.
grep -q -- '--star' "$TMP/shipframe-help.log"
grep -q -- '--no-star-ask' "$TMP/shipframe-help.log"

# Non-interactive install (not CI) prints the one-line hint without prompting
# and without writing the once-per-machine marker.
CI='' HOME="$STAR_HOME" XDG_STATE_HOME="$STAR_STATE" "$ROOT/install.sh" --openwork </dev/null >"$TMP/star-hint.log" 2>&1
grep -q 'a star helps other teams find it' "$TMP/star-hint.log"
[ ! -e "$STAR_STATE/shipframe/star-ask.once" ]

# Once the marker exists, every later run on the machine stays silent.
mkdir -p "$STAR_STATE/shipframe"
: > "$STAR_STATE/shipframe/star-ask.once"
CI='' HOME="$STAR_HOME" XDG_STATE_HOME="$STAR_STATE" "$ROOT/install.sh" --openwork </dev/null >"$TMP/star-silent.log" 2>&1
! grep -q 'a star helps other teams find it' "$TMP/star-silent.log"

# Opt-out flag and env var suppress the ask entirely.
rm -rf "$STAR_STATE"
CI='' HOME="$STAR_HOME" XDG_STATE_HOME="$STAR_STATE" "$ROOT/install.sh" --openwork --no-star-ask </dev/null >"$TMP/star-flag.log" 2>&1
! grep -q 'a star helps other teams find it' "$TMP/star-flag.log"
rm -rf "$STAR_STATE"
CI='' SHIPFRAME_NO_STAR_ASK=1 HOME="$STAR_HOME" XDG_STATE_HOME="$STAR_STATE" "$ROOT/install.sh" --openwork </dev/null >"$TMP/star-env.log" 2>&1
! grep -q 'a star helps other teams find it' "$TMP/star-env.log"

# CI never sees the ask.
rm -rf "$STAR_STATE"
CI=true HOME="$STAR_HOME" XDG_STATE_HOME="$STAR_STATE" "$ROOT/install.sh" --openwork </dev/null >"$TMP/star-ci.log" 2>&1
! grep -q 'a star helps other teams find it' "$TMP/star-ci.log"
rm -rf "$STAR_STATE"

# Project-memory opt-in suggestions belong only to successful installs.
for action_log in \
  "$TMP/shipframe-doctor-repo-only.log" \
  "$TMP/openwork-doctor.log" \
  "$TMP/shipframe-doctor-codex.log" \
  "$TMP/shipframe-doctor-opencode.log" \
  "$TMP/shipframe-doctor-opencode-disabled.log" \
  "$TMP/shipframe-doctor-opencode-enabled.log" \
  "$TMP/repair-dry-run.log" \
  "$TMP/quoted-path-repair.log" \
  "$TMP/shipframe-repair-claude.log" \
  "$TMP/shipframe-repair.log" \
  "$TMP/openwork-uninstall.log" \
  "$TMP/openwork-restore.log" \
  "$TMP/shipframe-uninstall-dry-run.log" \
  "$TMP/shipframe-uninstall.log"; do
  assert_file "$action_log"
  if grep -Fq 'Optional Git-backed project memory:' "$action_log"; then
    echo "Unexpected project-memory suggestion in: $action_log" >&2
    exit 1
  fi
done

# AGENTS.md-compatible target, --version, and upgrade.
AG_HOME="$TMP/agents-home"; AG_STATE="$TMP/agents-state"; AG_PROJ="$TMP/agents-project"
mkdir -p "$AG_HOME" "$AG_PROJ"
printf '# Project rules\n\nKeep me.\n' > "$AG_PROJ/AGENTS.md"
expected_version="$(node -p "require('$ROOT/.claude-plugin/plugin.json').version")"
[ "$(HOME="$AG_HOME" XDG_STATE_HOME="$AG_STATE" "$ROOT/install.sh" --version)" = "shipframe $expected_version" ]
if HOME="$AG_HOME" XDG_STATE_HOME="$AG_STATE" "$ROOT/install.sh" upgrade </dev/null >"$TMP/upgrade-empty.log" 2>&1; then
  echo "upgrade without recorded installs should fail" >&2; exit 1
fi
grep -Fq 'No recorded ShipFrame installs' "$TMP/upgrade-empty.log"
CI=true HOME="$AG_HOME" XDG_STATE_HOME="$AG_STATE" "$ROOT/install.sh" --agents --project-dir "$AG_PROJ" </dev/null >"$TMP/agents-install.log" 2>&1
[ -L "$AG_HOME/.agents/skills/code-review" ]
[ "$(grep -c 'BEGIN shipframe' "$AG_PROJ/AGENTS.md")" = 1 ]
grep -Fq 'Keep me.' "$AG_PROJ/AGENTS.md"
(cd "$TMP" && CI=true HOME="$AG_HOME" XDG_STATE_HOME="$AG_STATE" "$ROOT/install.sh" upgrade </dev/null >"$TMP/agents-upgrade.log" 2>&1)
grep -Fq 'Upgrading ShipFrame' "$TMP/agents-upgrade.log"
grep -Fq 'replaced managed block' "$TMP/agents-upgrade.log"
[ "$(grep -c 'BEGIN shipframe' "$AG_PROJ/AGENTS.md")" = 1 ]
HOME="$AG_HOME" XDG_STATE_HOME="$AG_STATE" "$ROOT/install.sh" --uninstall --agents --yes --project-dir "$AG_PROJ" </dev/null >"$TMP/agents-uninstall.log" 2>&1
! grep -q 'BEGIN shipframe' "$AG_PROJ/AGENTS.md"
grep -Fq 'Keep me.' "$AG_PROJ/AGENTS.md"
[ ! -e "$AG_HOME/.agents/skills/code-review" ]

# Several projects can use --agents: upgrade refreshes all of them, uninstalling one
# keeps the shared skills for the rest, and upgrade never brings back a removed one.
MP_HOME="$TMP/multi-home"; MP_STATE="$TMP/multi-state"
mkdir -p "$MP_HOME" "$TMP/multi-a" "$TMP/multi-b" "$TMP/multi-c"
mp_run() { CI=true HOME="$MP_HOME" XDG_STATE_HOME="$MP_STATE" "$ROOT/install.sh" "$@" </dev/null; }
for p in a b c; do mp_run --agents --project-dir "$TMP/multi-$p" >"$TMP/multi-install.log" 2>&1; done
rm -rf "$TMP/multi-c"
for p in a b; do sed 's/shipframe-block-version: 1/shipframe-block-version: OLD/' "$TMP/multi-$p/AGENTS.md" > "$TMP/multi.tmp"; cp "$TMP/multi.tmp" "$TMP/multi-$p/AGENTS.md"; done
mp_run upgrade >"$TMP/multi-upgrade.log" 2>&1
for p in a b; do grep -Fq 'shipframe-block-version: 1' "$TMP/multi-$p/AGENTS.md" || { echo "upgrade missed project $p" >&2; exit 1; }; done
[ ! -e "$TMP/multi-c" ]
mp_run --uninstall --agents --project-dir "$TMP/multi-a" >"$TMP/multi-dry.log" 2>&1
grep -Fq 'BEGIN shipframe' "$TMP/multi-a/AGENTS.md"
mp_run --uninstall --agents --yes --project-dir "$TMP/multi-a" >"$TMP/multi-uninstall.log" 2>&1
[ -L "$MP_HOME/.agents/skills/code-review" ] || { echo "uninstalling one project removed skills another uses" >&2; exit 1; }
mp_run upgrade >"$TMP/multi-upgrade2.log" 2>&1
if grep -q 'BEGIN shipframe' "$TMP/multi-a/AGENTS.md"; then echo "upgrade reinstalled an uninstalled project" >&2; exit 1; fi
mp_run --codex --project-dir "$TMP/multi-b" >"$TMP/multi-codex.log" 2>&1
mp_run --uninstall --codex --yes --project-dir "$TMP/multi-b" >>"$TMP/multi-codex.log" 2>&1
[ -L "$MP_HOME/.agents/skills/code-review" ] || { echo "uninstalling codex removed skills --agents uses" >&2; exit 1; }
mp_run upgrade >"$TMP/multi-upgrade3.log" 2>&1
[ ! -e "$MP_HOME/.codex/skills/code-review" ] || { echo "upgrade reinstalled the uninstalled codex target" >&2; exit 1; }
mp_run --uninstall --agents --yes --project-dir "$TMP/multi-b" >>"$TMP/multi-uninstall.log" 2>&1
[ ! -e "$MP_HOME/.agents/skills/code-review" ]
if mp_run upgrade >"$TMP/multi-upgrade4.log" 2>&1; then echo "nothing should be left to upgrade" >&2; exit 1; fi

# Output: a summary by default, one line per skill with --verbose, no ANSI codes
# or banner when stdout is not a terminal.
mp_run --agents --project-dir "$TMP/multi-b" >"$TMP/quiet.log" 2>&1
if grep -Fq '  link code-review' "$TMP/quiet.log"; then echo "default output should not list every skill" >&2; exit 1; fi
grep -Eq 'Linked +: [0-9]+' "$TMP/quiet.log"
if grep -q "$(printf '\033')" "$TMP/quiet.log"; then echo "ANSI codes in non-terminal output" >&2; exit 1; fi
mp_run --agents --verbose --project-dir "$TMP/multi-b" >"$TMP/verbose.log" 2>&1
grep -Fq '  ok code-review' "$TMP/verbose.log"

# init is also reachable through install.sh (Homebrew, one-line and clone installs).
mkdir -p "$TMP/init-project"; printf 'module example.com/app\n' > "$TMP/init-project/go.mod"
mp_run init --dry-run --project-dir "$TMP/init-project" >"$TMP/init-dry.log" 2>&1
grep -Fq '### go' "$TMP/init-dry.log"; [ ! -e "$TMP/init-project/.shipframe" ]
mp_run init --project-dir "$TMP/init-project" >"$TMP/init.log" 2>&1
[ -f "$TMP/init-project/.shipframe/profile.md" ]

# Native Windows (Git Bash) without symlink permission: simulate MINGW uname and
# a failing ln, and expect marked copies that upgrade refreshes and uninstall removes.
WIN_BIN="$TMP/win-bin"; WIN_HOME="$TMP/win-home"; WIN_STATE="$TMP/win-state"
mkdir -p "$WIN_BIN" "$WIN_HOME"
printf '#!/usr/bin/env bash\necho MINGW64_NT-10.0-19045\n' > "$WIN_BIN/uname"
printf '#!/usr/bin/env bash\necho "ln: Operation not permitted" >&2\nexit 1\n' > "$WIN_BIN/ln"
chmod +x "$WIN_BIN/uname" "$WIN_BIN/ln"
win_run() { CI=true HOME="$WIN_HOME" XDG_STATE_HOME="$WIN_STATE" PATH="$WIN_BIN:$PATH" "$ROOT/install.sh" "$@" </dev/null; }
win_run --codex --verbose --project-dir "$TMP" >"$TMP/win-codex.log" 2>&1
win_run --opencode --project-dir "$TMP" >"$TMP/win-opencode.log" 2>&1
for d in "$WIN_HOME/.agents/skills/code-review" "$WIN_HOME/.codex/skills/code-review" "$WIN_HOME/.config/opencode/skills/code-review"; do
  [ -d "$d" ] && [ ! -L "$d" ] && [ -f "$d/SKILL.md" ]
  [ "$(cat "$d/.shipframe-copy")" = "$ROOT/skills/code-review" ]
done
[ "$(cat "$WIN_HOME/.config/opencode/plugins/shipframe-prompt-router/.shipframe-copy")" = "$ROOT/opencode" ]
grep -Fq '  copy code-review' "$TMP/win-codex.log"
node -e "const m=require(process.argv[1]);const a=m.installs.find(i=>i.target==='codex').artifacts;if(!a.some(x=>x.type==='copy'&&x.path.endsWith('/.agents/skills/code-review')))process.exit(1)" "$WIN_STATE/shipframe/install-state.json"
rm "$WIN_HOME/.agents/skills/code-review/SKILL.md"
(cd "$TMP" && CI=true HOME="$WIN_HOME" XDG_STATE_HOME="$WIN_STATE" PATH="$WIN_BIN:$PATH" "$ROOT/install.sh" upgrade --verbose </dev/null >"$TMP/win-upgrade.log" 2>&1)
grep -Fq 'refresh code-review (copy)' "$TMP/win-upgrade.log"
[ -f "$WIN_HOME/.agents/skills/code-review/SKILL.md" ]
win_run --doctor --codex >"$TMP/win-doctor.log" 2>&1 || true
grep -Fq 'Agent Skills (Codex) copies' "$TMP/win-doctor.log"
win_run --uninstall --codex --yes --project-dir "$TMP" >"$TMP/win-uninstall.log" 2>&1
win_run --uninstall --opencode --yes --project-dir "$TMP" >>"$TMP/win-uninstall.log" 2>&1
[ ! -e "$WIN_HOME/.agents/skills/code-review" ] && [ ! -e "$WIN_HOME/.codex/skills/code-review" ]
[ ! -e "$WIN_HOME/.config/opencode/skills/code-review" ] && [ ! -e "$WIN_HOME/.config/opencode/plugins/shipframe-prompt-router" ]
# A real directory without the marker is user-owned and must survive uninstall.
cp -R "$ROOT/skills/tdd" "$WIN_HOME/.agents/skills/tdd"
win_run --uninstall --codex --yes --project-dir "$TMP" >>"$TMP/win-uninstall.log" 2>&1
[ -f "$WIN_HOME/.agents/skills/tdd/SKILL.md" ]

[ "$REPO_MEMORY_BEFORE" = "$(repo_memory_snapshot)" ] || { echo "Installer changed repository project-memory state" >&2; exit 1; }

echo "test-install ok"
