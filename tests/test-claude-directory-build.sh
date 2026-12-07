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
if find "$out" -type f ! -name "*.md" ! -name "*.json" ! -name "*.png" ! -name LICENSE | grep .; then
  echo "non-Markdown files would be refused by the directory" >&2
  exit 1
fi
if grep -rn "project-memory-state" "$out"; then
  echo "a skill still points at the bundled state script" >&2
  exit 1
fi
python3 - "$out" <<'PY'
import pathlib, sys
safe = {"Read", "Grep", "Glob", "LS"}
for skill in pathlib.Path(sys.argv[1]).glob("skills/*/SKILL.md"):
    head = skill.read_text(encoding="utf-8").split("\n---", 1)[0]
    for line in head.splitlines():
        if line.startswith("allowed-tools:"):
            extra = set(line.split(":", 1)[1].split()) - safe
            assert not extra, f"{skill}: {sorted(extra)}"
PY
# Agent and skill frontmatter: one plain `key: value` line per entry, no `skills` key.
python3 - "$out" <<'PY'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
for path in list(root.glob("agents/*.md")) + list(root.glob("skills/*/SKILL.md")):
    lines = path.read_text(encoding="utf-8").split("\n")
    assert lines[0] == "---", path
    head = lines[1:lines.index("---", 1)]
    for line in head:
        assert re.match(r"^[a-z][a-z-]*: \S", line), f"{path}: {line!r}"
    keys = [line.split(":", 1)[0] for line in head]
    assert "skills" not in keys, path
    assert {"name", "description"} <= set(keys), path
PY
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
