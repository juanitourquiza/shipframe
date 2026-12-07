#!/usr/bin/env python3
"""Unit checks for the Hermes scan guard in scripts/check-contracts.py."""
import importlib.util
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("check_contracts", ROOT / "scripts" / "check-contracts.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
pattern = module.HERMES_SHELL_WRITE

flagged = [
    "`<project-dir>/AGENTS.md`",
    "echo x >> AGENTS.md",
    "echo x > ~/.claude/CLAUDE.md",
    "cat rules > .cursorrules",
]
allowed = [
    "PROJECT_DIR/AGENTS.md",
    "> Note: AGENTS.md is preserved.",
    "routing -> AGENTS.md block",
    "AGENTS.md.bak",
]
failures = [f"should flag: {line}" for line in flagged if not pattern.search(line)]
failures += [f"should allow: {line}" for line in allowed if pattern.search(line)]
result = subprocess.run([sys.executable, str(ROOT / "scripts" / "check-contracts.py")], capture_output=True, text=True)
if result.returncode != 0:
    failures.append("check-contracts.py fails on the tree:\n" + result.stderr)
if failures:
    print("\n".join(failures), file=sys.stderr)
    sys.exit(1)
print("check-contracts Hermes guard ok")
