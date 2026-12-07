#!/usr/bin/env python3
"""Build the ShipFrame plugin variant submitted to the Claude plugin directory.

For organizations that are not Verified, the directory refuses command hooks,
local (stdio) MCP servers, scripts and other non-Markdown files, and
`allowed-tools` entries beyond Read, Grep, Glob and LS. This variant ships the
skills and agents without hooks, `.mcp.json`, `bin/`, bundled scripts, or the
Playwright agents that need the local MCP server, and trims `allowed-tools`
(tools left out still work; Claude asks for permission instead of
pre-approving them). The full plugin (with hooks) stays installable from the repository's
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

# Pre-approved tools the directory accepts from organizations that are not Verified.
DIRECTORY_SAFE_TOOLS = ("Read", "Grep", "Glob", "LS")

# project-memory-state.sh only reads and writes one local Git config key; the
# directory build states the equivalent git commands instead of shipping it.
STATE_KEY = "shipframe.memory.setup"
STATE_GET = f"`git -C <repo-root> config --local --get {STATE_KEY}` (empty means `unconfigured`)"
SCRIPT_REWRITES = (
    (" (or invoke `project-memory-state.sh status <repo-root>` from the installed skill bundle)", ""),
    (
        "Resolve this invoked skill's installed directory, read its `scripts/project-memory-state.sh`, "
        "and run it with `bash ... status <repo-root>`.",
        f"Read the local state with {STATE_GET}; otherwise it is `enabled` or `declined`. Record a choice "
        f"with `git -C <repo-root> config --local --replace-all {STATE_KEY} <declined|enabled>` and clear it "
        f"with `git -C <repo-root> config --local --unset-all {STATE_KEY}`.",
    ),
    ("`project-memory-state.sh status <repo-root>`", STATE_GET),
)

README = """# ShipFrame (Claude plugin directory build)

AI coding workflows for teams that plan, prove, and ship: {skills} skills and
{agents} agents that plan before coding, write the failing test first, review
diffs for quality and security, and refuse to call a release done without
evidence.

This branch is generated from https://github.com/juanitourquiza/shipframe by
`scripts/build-claude-directory-plugin.py` on every release. It leaves out the
prompt-routing hooks, the local Playwright MCP server, bundled scripts and
pre-approved tools beyond Read/Grep/Glob/LS, which the Claude directory accepts
only from verified organizations. For the full plugin:

```
/plugin marketplace add juanitourquiza/shipframe
/plugin install shipframe@shipframe
```

Do not edit this branch by hand; changes go to `main`.
"""


def trim_allowed_tools(text: str) -> str:
    lines = text.split("\n")
    if not lines or lines[0] != "---":
        return text
    for index, line in enumerate(lines[1:], start=1):
        if line == "---":
            break
        if line.startswith("allowed-tools:"):
            kept = [tool for tool in line.split(":", 1)[1].split() if tool in DIRECTORY_SAFE_TOOLS]
            if kept:
                lines[index] = "allowed-tools: " + " ".join(kept)
            else:
                del lines[index]
            break
    return "\n".join(lines)


def adapt_skill(text: str) -> str:
    for old, new in SCRIPT_REWRITES:
        text = text.replace(old, new)
    return trim_allowed_tools(text)


def parse_frontmatter(text: str) -> tuple[list[tuple[str, object]], str]:
    """Parse the simple YAML subset our agents use: scalars, `>`/`|` blocks, `- item` lists."""
    lines = text.split("\n")
    if lines[0] != "---":
        raise ValueError("missing frontmatter")
    end = lines.index("---", 1)
    fields: list[tuple[str, object]] = []
    index = 1
    while index < end:
        key, _, value = lines[index].partition(":")
        value = value.strip()
        index += 1
        block = []
        while index < end and (lines[index].startswith(" ") or not lines[index].strip()):
            block.append(lines[index].strip())
            index += 1
        if value in (">", "|", ">-", "|-"):
            fields.append((key, " ".join(part for part in block if part)))
        elif not value and block and all(part.startswith("- ") for part in block if part):
            fields.append((key, [part[2:].strip() for part in block if part]))
        else:
            fields.append((key, value.strip("\"'")))
    return fields, "\n".join(lines[end + 1:])


def adapt_agent(text: str) -> str:
    """Rewrite agent frontmatter as plain one-line `key: value` entries.

    The directory refuses (for organizations that are not Verified) frontmatter
    keys outside its allowed list, such as `skills`, and multi-line values.
    Preloaded skills move into the body as an instruction instead.
    """
    fields, body = parse_frontmatter(text)
    out = ["---"]
    skills: list[str] = []
    for key, value in fields:
        if key == "skills":
            skills = list(value) if isinstance(value, list) else [str(value)]
            continue
        if isinstance(value, list):
            value = ", ".join(value)
        if key == "description":
            value = json.dumps(value, ensure_ascii=False)
        out.append(f"{key}: {value}")
    out.append("---")
    if skills:
        names = ", ".join(f"`{name}`" for name in skills)
        body = f"\nBefore you start, load these ShipFrame skills and follow them: {names}.\n" + body
    return "\n".join(out) + "\n" + body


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

    # Markdown only: the directory refuses scripts and other restricted files.
    for source in sorted((root / "skills").rglob("*.md")):
        target = output / "skills" / source.relative_to(root / "skills")
        target.parent.mkdir(parents=True, exist_ok=True)
        text = source.read_text(encoding="utf-8")
        target.write_text(adapt_skill(text) if source.name == "SKILL.md" else text, encoding="utf-8")
    (output / "agents").mkdir()
    agents = sorted(p for p in (root / "agents").glob("*.md") if p.name not in EXCLUDED_AGENTS)
    for agent in agents:
        (output / "agents" / agent.name).write_text(adapt_agent(agent.read_text(encoding="utf-8")), encoding="utf-8")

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
