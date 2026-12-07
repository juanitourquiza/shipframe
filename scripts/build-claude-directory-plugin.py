#!/usr/bin/env python3
"""Build the ShipFrame plugin variant submitted to the Claude plugin directory.

The directory accepts command hooks and local (stdio) MCP servers only from
Verified organizations, so this variant ships the skills and agents without
hooks, `.mcp.json`, `bin/`, or the Playwright agents that need the local MCP
server. The full plugin (with hooks) stays installable from the repository's
own marketplace. The release workflow publishes this folder to the
`claude-directory` branch, which the directory tracks.
"""

from __future__ import annotations

import argparse
import json
import shutil
from pathlib import Path

# Agents that only work with the local playwright-test MCP server.
EXCLUDED_AGENTS = {
    "playwright-test-generator.md",
    "playwright-test-healer.md",
    "playwright-test-planner.md",
}

README = """# ShipFrame (Claude plugin directory build)

AI coding workflows for teams that plan, prove, and ship: {skills} skills and
{agents} agents that plan before coding, write the failing test first, review
diffs for quality and security, and refuse to call a release done without
evidence.

This branch is generated from https://github.com/juanitourquiza/shipframe by
`scripts/build-claude-directory-plugin.py` on every release. It leaves out the
prompt-routing hooks and the local Playwright MCP server, which the Claude
directory accepts only from verified organizations. For the full plugin:

```
/plugin marketplace add juanitourquiza/shipframe
/plugin install shipframe@shipframe
```

Do not edit this branch by hand; changes go to `main`.
"""


def repo_root() -> Path:
    return Path(__file__).resolve().parents[1]


def build(output: Path) -> Path:
    root = repo_root()
    if output.exists():
        shutil.rmtree(output)
    (output / ".claude-plugin").mkdir(parents=True)

    manifest = json.loads((root / ".claude-plugin" / "plugin.json").read_text(encoding="utf-8"))
    for key in ("hooks", "mcpServers"):
        manifest.pop(key, None)
    manifest.setdefault("homepage", "https://shipframe.hackeruna.com/")
    manifest.setdefault("repository", "https://github.com/juanitourquiza/shipframe")
    (output / ".claude-plugin" / "plugin.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    shutil.copy2(root / ".claude-plugin" / "icon.png", output / ".claude-plugin" / "icon.png")

    ignore = shutil.ignore_patterns(".DS_Store", "__pycache__", "*.pyc")
    shutil.copytree(root / "skills", output / "skills", ignore=ignore)
    (output / "agents").mkdir()
    agents = sorted(p for p in (root / "agents").glob("*.md") if p.name not in EXCLUDED_AGENTS)
    for agent in agents:
        shutil.copy2(agent, output / "agents" / agent.name)

    for name in ("LICENSE", "PRIVACY.md", "TERMS.md", "THIRD_PARTY_NOTICES.md"):
        if (root / name).is_file():
            shutil.copy2(root / name, output / name)
    skills = len(list((output / "skills").glob("*/SKILL.md")))
    (output / "README.md").write_text(README.format(skills=skills, agents=len(agents)), encoding="utf-8")
    return output


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--output-dir", default="dist/claude-directory")
    args = parser.parse_args()
    output = build((repo_root() / args.output_dir).resolve())
    print(f"Claude directory plugin: {output}")


if __name__ == "__main__":
    main()
