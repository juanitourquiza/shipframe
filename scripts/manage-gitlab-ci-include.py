#!/usr/bin/env python3
"""Idempotently wire ShipFrame's local CI include and root-level MR job rules."""
from __future__ import annotations

import argparse
import os
import re
import sys
import tempfile
from pathlib import Path

INCLUDE = ".gitlab/ci/shipframe-review.yml"
INCLUDE_MARKER = "# shipframe-pr-review-managed-include"
JOB = "shipframe-ai-mr-review"
JOB_MARKER = "# shipframe-pr-review-managed-job"
JOB_BLOCK = (
    f"\n{JOB}:\n"
    "  extends: .shipframe-ai-mr-review-template\n"
    "  rules:\n"
    '    - if: \'$CI_PIPELINE_SOURCE == "merge_request_event" && $CI_MERGE_REQUEST_EVENT_TYPE == "detached" && $CI_MERGE_REQUEST_SOURCE_PROJECT_ID == $CI_PROJECT_ID\'\n'
    "    - when: never\n"
    f"{JOB_MARKER}\n"
)


def ensure_mr_pipeline_allowed(lines: list[str]) -> None:
    workflow_line = next((line.rstrip("\r\n") for line in lines if re.match(r"^workflow:", line)), None)
    if workflow_line is not None and not re.fullmatch(r"workflow:\s*(?:#.*)?", workflow_line):
        raise ValueError(
            "inline workflow configuration is not supported; convert it to block style "
            "and add a compatible merge_request_event rule before installing"
        )
    start = next((i for i, line in enumerate(lines) if re.match(r"^workflow:\s*$", line.rstrip("\r\n"))), None)
    if start is None:
        return
    end = next((i for i in range(start + 1, len(lines)) if lines[i].strip() and not lines[i].startswith((" ", "\t", "#"))), len(lines))
    workflow_rules = [strip_yaml_comments(line) for line in lines[start:end]]
    # Fail closed unless an actual workflow rule selects MR pipelines. A token
    # in `name`, a comment, or a `when: never` rule must not count as support.
    positive_rule_indexes = [index for index, line in enumerate(workflow_rules) if (
        re.match(r"^\s*-\s*if:\s*", line)
        and re.search(r"\bCI_PIPELINE_SOURCE\s*==\s*['\"]?merge_request_event\b", line)
    )]
    denied_rule_indexes = [index for index, line in enumerate(workflow_rules) if (
        re.match(r"^\s*-\s*if:\s*.*CI_PIPELINE_SOURCE.*merge_request_event", line)
        and re.search(r"\n\s*when:\s*never\b", "\n".join(workflow_rules[index : index + 3]))
    )]
    unconditional_denies = [index for index, line in enumerate(workflow_rules) if re.match(r"^\s*-\s*when:\s*never\b", line)]
    allows_merge_requests = bool(positive_rule_indexes) and not any(
        denied < positive_rule_indexes[0] for denied in denied_rule_indexes + unconditional_denies
    )
    if not allows_merge_requests:
        raise ValueError(
            "existing top-level workflow rules do not allow merge_request_event; "
            "add a compatible MR workflow rule, then rerun the installer"
        )


def declared_stages(lines: list[str]) -> list[str] | None:
    """Return the top-level `stages:` list, or None when absent or not safely readable."""
    start = next((i for i, line in enumerate(lines) if re.match(r"^stages:", line)), None)
    if start is None:
        return None
    inline = strip_yaml_comments(lines[start].rstrip("\r\n")).split(":", 1)[1].strip()
    if inline:
        if not (inline.startswith("[") and inline.endswith("]")):
            return None  # anchors, aliases, scalars or multiline flow lists
        items = split_flow_items(inline[1:-1])
    else:
        items = []
        for line in lines[start + 1 :]:
            if line.strip() and not line.startswith((" ", "\t", "#")):
                break
            content = strip_yaml_comments(line.rstrip("\r\n")).strip()
            if not content:
                continue
            if not content.startswith("- "):
                return None
            items.append(content[2:].strip())
    return [item.strip("'\"") for item in items]


def ensure_test_stage_declared(lines: list[str]) -> None:
    # The managed job runs in `test`; GitLab rejects jobs whose stage is not declared.
    stages = declared_stages(lines)
    if stages is not None and "test" not in stages:
        raise ValueError(
            "top-level stages do not include 'test', which the ShipFrame review job uses; "
            "add test to the stages list in .gitlab-ci.yml, then rerun the installer"
        )


def strip_yaml_comments(line: str) -> str:
    quote = ""
    escaped = False
    for index, char in enumerate(line):
        if escaped:
            escaped = False
            continue
        if quote == '"' and char == "\\":
            escaped = True
            continue
        if quote:
            if char == quote:
                quote = ""
            continue
        if char in ("'", '"'):
            quote = char
        elif char == "#" and (index == 0 or line[index - 1].isspace()):
            return line[:index]
    return line


def add_include(source: str) -> str:
    lines = source.splitlines(keepends=True)
    if INCLUDE in source:
        return source
    include_index = next((i for i, line in enumerate(lines) if re.match(r"^include:", line)), None)
    if include_index is None:
        prefix = "---\n" if lines and lines[0].strip() == "---" else ""
        body = "".join(lines[1:]) if prefix else source
        return prefix + f"include:\n  - local: '{INCLUDE}' {INCLUDE_MARKER}\n" + body

    inline, comment = split_inline_comment(lines[include_index].split(":", 1)[1].strip())
    if inline:
        if inline.startswith("[") and not inline.endswith("]"):
            raise ValueError(
                "multiline flow-style include is not supported; convert it to a block list "
                "and rerun the installer"
            )
        if inline.startswith("[") and inline.endswith("]"):
            entries = split_flow_items(inline[1:-1])
        elif inline.startswith("{") and inline.endswith("}"):
            entries = [inline]
        else:
            entries = [inline]
        if not entries and not comment:
            entries = []
        elif not entries and comment:
            entries = []
        # Convert flow/scalar notation into a block list, retaining each existing
        # include as one item so removal can delete only ShipFrame's marked entry.
        replacement = [f"include:{(' ' + comment) if comment else ''}\n"]
        replacement.extend(f"  - {entry}\n" for entry in entries)
        replacement.append(f"  - local: '{INCLUDE}' {INCLUDE_MARKER}\n")
        lines[include_index : include_index + 1] = replacement
        return "".join(lines)

    end = include_index + 1
    while end < len(lines):
        line = lines[end]
        if line.strip() and not line.startswith((" ", "\t", "#")):
            break
        end += 1
    children = [line for line in lines[include_index + 1 : end] if line.strip() and not line.lstrip().startswith("#")]
    if children and not any(re.match(r"^\s*-\s", line) for line in children):
        raise ValueError("top-level include is a mapping, not a list; add the local include manually to avoid rewriting existing CI YAML")
    lines.insert(end, f"  - local: '{INCLUDE}' {INCLUDE_MARKER}\n")
    return "".join(lines)


def split_inline_comment(value: str) -> tuple[str, str]:
    quote = ""
    escaped = False
    for index, char in enumerate(value):
        if escaped:
            escaped = False
            continue
        if quote == '"' and char == "\\":
            escaped = True
            continue
        if quote:
            if char == quote:
                quote = ""
            continue
        if char in ("'", '"'):
            quote = char
        elif char == "#" and (index == 0 or value[index - 1].isspace()):
            return value[:index].rstrip(), value[index:].strip()
    return value, ""


def split_flow_items(value: str) -> list[str]:
    items: list[str] = []
    start = 0
    depth = 0
    quote = ""
    escaped = False
    for index, char in enumerate(value):
        if escaped:
            escaped = False
            continue
        if quote == '"' and char == "\\":
            escaped = True
            continue
        if quote:
            if char == quote:
                quote = ""
            continue
        if char in ("'", '"'):
            quote = char
        elif char in "[{":
            depth += 1
        elif char in "]}":
            depth -= 1
        elif char == "," and depth == 0:
            item = value[start:index].strip()
            if item:
                items.append(item)
            start = index + 1
    item = value[start:].strip()
    if item:
        items.append(item)
    if depth != 0 or quote:
        raise ValueError("invalid inline include value; fix its brackets/quotes and retry")
    return items


def updated_content(path: Path) -> str:
    source = path.read_text(encoding="utf-8") if path.exists() else ""
    lines = source.splitlines(keepends=True)
    ensure_mr_pipeline_allowed(lines)
    ensure_test_stage_declared(lines)
    job_match = re.search(rf"^{re.escape(JOB)}\s*:", source, re.MULTILINE)
    if job_match and JOB_MARKER not in source:
        raise ValueError(f"a {JOB} job already exists; rename it before installing ShipFrame's managed job")
    if INCLUDE not in source:
        source = add_include(source)
    if JOB_MARKER not in source:
        if source and not source.endswith("\n"):
            source += "\n"
        source += JOB_BLOCK
    return source


def remove_managed(path: Path) -> None:
    if not path.exists():
        return
    source = path.read_text(encoding="utf-8")
    generated = f"include:\n  - local: '{INCLUDE}' {INCLUDE_MARKER}\n" + JOB_BLOCK
    if source == generated:
        path.unlink()
        return
    source = re.sub(
        rf"(?m)^\n?{re.escape(JOB)}:\n(?:[ \t].*\n)*{re.escape(JOB_MARKER)}\n?",
        "\n",
        source,
    )
    lines = source.splitlines(keepends=True)
    lines = [line for line in lines if not (INCLUDE_MARKER in line and INCLUDE in line)]
    # Removing the only ShipFrame include from a prior `include: []` must not
    # leave a null-valued `include:` key next to other root CI settings.
    for index, line in enumerate(lines):
        if re.match(r"^include:\s*$", line.rstrip("\r\n")):
            next_content = next((item for item in lines[index + 1 :] if item.strip() and not item.lstrip().startswith("#")), None)
            if next_content is None or not next_content.startswith((" ", "\t")):
                lines[index] = ""
            break
    result = "".join(lines)
    if result == "include:\n":
        result = ""
    if result:
        path.write_text(result, encoding="utf-8")
    else:
        path.unlink()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--remove", action="store_true")
    parser.add_argument("config", type=Path)
    parser.add_argument("template", type=Path, nargs="?")
    args = parser.parse_args()
    if args.remove:
        remove_managed(args.config)
        return 0
    try:
        result = updated_content(args.config)
        if args.template is not None:
            result_template = args.template.read_text(encoding="utf-8")
            # Keep template installation atomic with respect to safety checks.
            if ".shipframe-ai-mr-review-template:" not in result_template:
                raise ValueError("GitLab review template must define the hidden ShipFrame job")
    except (OSError, ValueError) as exc:
        print(f"Error: could not safely update {args.config}: {exc}", file=sys.stderr)
        return 2
    if args.check:
        return 0
    args.config.parent.mkdir(parents=True, exist_ok=True)
    mode = (args.config.stat().st_mode & 0o777) if args.config.exists() else 0o644
    fd, temp_name = tempfile.mkstemp(prefix=f".{args.config.name}.", dir=args.config.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(result)
        os.chmod(temp_name, mode)
        os.replace(temp_name, args.config)
    finally:
        if os.path.exists(temp_name):
            os.unlink(temp_name)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
