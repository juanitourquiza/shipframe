#!/usr/bin/env bash
# The Claude directory variant must carry no hooks, local MCP servers, or bin/.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
out="$tmp_dir/plugin"

python3 "$repo_root/scripts/build-claude-directory-plugin.py" --output-dir "$out" >/dev/null

[[ -f "$out/.claude-plugin/plugin.json" ]]
[[ -f "$out/.claude-plugin/icon.png" ]]
[[ -f "$out/README.md" ]]
for forbidden in hooks .mcp.json bin dist; do
  [[ ! -e "$out/$forbidden" ]] || { echo "unexpected $forbidden in directory build" >&2; exit 1; }
done
if grep -rl "mcp__playwright-test__" "$out/agents" >/dev/null; then
  echo "an agent still needs the local Playwright MCP server" >&2
  exit 1
fi
diff <(cd "$repo_root/skills" && ls -d */ | sort) <(cd "$out/skills" && ls -d */ | sort)
python3 - "$out/.claude-plugin/plugin.json" "$repo_root/.claude-plugin/plugin.json" <<'PY'
import json, sys
built, source = (json.load(open(p)) for p in sys.argv[1:])
assert built["name"] == source["name"] == "shipframe"
assert built["version"] == source["version"]
assert "hooks" not in built and "mcpServers" not in built
PY

if command -v claude >/dev/null 2>&1; then
  claude plugin validate "$out" --profile directory --strict >/dev/null
fi
echo "claude directory build ok"
