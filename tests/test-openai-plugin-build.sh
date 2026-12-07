#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

python3 "$repo_root/scripts/build-openai-plugin.py" --output-dir "$tmp_dir" >/tmp/shipframe-openai-plugin-build.log

bundle="$tmp_dir/shipframe"
manifest="$bundle/.codex-plugin/plugin.json"

[[ -f "$manifest" ]]
[[ -f "$tmp_dir/shipframe-openai-plugin.zip" ]]
python3 -c 'import sys,zipfile; n=zipfile.ZipFile(sys.argv[1]).namelist(); assert ".codex-plugin/plugin.json" in n, n[:5]' "$tmp_dir/shipframe-openai-plugin.zip"
[[ -f "$bundle/assets/icon.png" ]]
[[ -f "$bundle/assets/logo.png" ]]
# The OpenAI plugin directory rejects packages that contain hooks.
[[ ! -e "$bundle/hooks" ]]

python3 - "$manifest" "$bundle/assets/icon.png" "$bundle/assets/logo.png" "$repo_root/.claude-plugin/plugin.json" <<'PY'
import json
import struct
import sys
from pathlib import Path

def png_dimensions(path: str) -> tuple[int, int]:
    data = Path(path).read_bytes()
    assert data.startswith(b"\x89PNG\r\n\x1a\n")
    return struct.unpack(">II", data[16:24])

manifest = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
source_version = json.loads(Path(sys.argv[4]).read_text(encoding="utf-8"))["version"]
assert manifest["name"] == "shipframe"
assert manifest["version"] == source_version
assert manifest["skills"] == "./skills/"
assert manifest["interface"]["developerName"] == "Juan Urquiza"
assert manifest["interface"]["composerIcon"] == "./assets/icon.png"
assert manifest["interface"]["logo"] == "./assets/logo.png"
assert len(manifest["interface"]["defaultPrompt"]) <= 3
assert len(manifest["interface"]["displayName"]) <= 30
assert len(manifest["interface"]["shortDescription"]) <= 30
assert len(manifest["interface"]["longDescription"]) <= 4000
assert "mcpServers" not in manifest
assert "apps" not in manifest
assert png_dimensions(sys.argv[2]) == (512, 512)
assert png_dimensions(sys.argv[3]) == (512, 512)
assert "hooks" not in manifest
root = Path(sys.argv[4]).parent.parent
for field, doc in (("privacyPolicyURL", "PRIVACY.md"), ("termsOfServiceURL", "TERMS.md")):
    url = manifest["interface"][field]
    assert url.endswith("/blob/main/" + doc), url
    assert (root / doc).is_file(), doc
assert manifest["interface"]["supportURL"].startswith("https://")
PY

expected_skills=()
# Same discovery rule as the builder: skills/*/SKILL.md (no hidden directories).
for skill_md in "$repo_root"/skills/*/SKILL.md; do
  expected_skills+=("$(basename "$(dirname "$skill_md")")")
done
# Floor, not an exact count: it catches a builder that silently drops skills.
[[ "${#expected_skills[@]}" -ge 44 ]]

actual_count="$(find "$bundle/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"
[[ "$actual_count" == "${#expected_skills[@]}" ]]

# Same set, not just the same count.
diff <(printf '%s\n' "${expected_skills[@]}") <(ls "$bundle/skills" | sort)

# Claude plugin directory listing icon: square PNG, 512-2048 px.
python3 - "$repo_root/.claude-plugin/icon.png" <<'PY'
import struct, sys
from pathlib import Path
data = Path(sys.argv[1]).read_bytes()
assert data.startswith(b"\x89PNG\r\n\x1a\n")
width, height = struct.unpack(">II", data[16:24])
assert width == height and 512 <= width <= 2048, (width, height)
PY

if command -v codex >/dev/null 2>&1; then
  market_root="$tmp_dir/marketplace"
  mkdir -p "$market_root/.agents/plugins" "$market_root/plugins"
  cp -R "$bundle" "$market_root/plugins/shipframe"
  cat > "$market_root/.agents/plugins/marketplace.json" <<'JSON'
{
  "name": "shipframe-local",
  "interface": {"displayName": "ShipFrame Local"},
  "plugins": [
    {
      "name": "shipframe",
      "source": {"source": "local", "path": "./plugins/shipframe"},
      "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
      "category": "Productivity"
    }
  ]
}
JSON
  mkdir -p "$tmp_dir/home" "$tmp_dir/codex"
  HOME="$tmp_dir/home" CODEX_HOME="$tmp_dir/codex" codex plugin marketplace add "$market_root" --json >/tmp/shipframe-openai-marketplace-add.json
  HOME="$tmp_dir/home" CODEX_HOME="$tmp_dir/codex" codex plugin list --available --json | grep 'shipframe@shipframe-local' >/dev/null
  HOME="$tmp_dir/home" CODEX_HOME="$tmp_dir/codex" codex plugin add shipframe@shipframe-local --json >/tmp/shipframe-openai-plugin-add.json
  plugin_version="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$repo_root/.claude-plugin/plugin.json")"
  [[ -f "$tmp_dir/codex/plugins/cache/shipframe-local/shipframe/$plugin_version/.codex-plugin/plugin.json" ]]
fi
