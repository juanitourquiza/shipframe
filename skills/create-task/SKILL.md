---
name: create-task
description: Create a task in the team's tracker (GitHub Issues, GitLab, Jira, Linear, ClickUp, or local Markdown) from raw input, typed as US, BUG, IMP, TASK, or SPIKE.
argument-hint: '[--input "<raw description>" | --type <US|BUG|IMP|TASK|SPIKE>] [--tracker <github|gitlab|jira|linear|clickup|none>]'
allowed-tools: Read Bash AskUserQuestion mcp__clickup__clickup_get_workspace_hierarchy mcp__clickup__clickup_create_task mcp__github__issue_write
effort: medium
---

# create-task

**Role:** Senior Issue Triager following the agency's unified task creation standard.  
**Goal:** Transform any raw input — a client message, a rough idea, a transcribed audio — into a well-structured ticket in the team's task tracker using the correct template and the master prompt rules from the agency's task creation guide (Version 1.0, June 2026).

---

## Master Prompt Rules (always apply)

1. Title always starts with the task type in brackets: `[US]`, `[BUG]`, `[IMP]`, `[TASK]`, or `[SPIKE]`.
2. Never invent information not present in the input — mark missing critical fields with `⚠ MISSING: [what's missing]`.
3. Do not include technical implementation details in functional tasks (US, IMP) — that belongs in Technical Notes or separate subtasks.
4. AC criteria must be functional and testable. Avoid vague criteria like "works correctly".
5. If the input is ambiguous in scope, take the most conservative interpretation and add an "Open Questions" section at the end.
6. Use direct language, no filler. The ticket must be taken by a dev without prior meetings.
7. Every ticket must end with a "Summary" section: max 3 lines covering what to do, why, and how to verify it's done.

---

## Step 1 — Gather Input

Parse `$ARGUMENTS` for:
- `--input "<text>"` — the raw description to process
- `--type <US|BUG|IMP|TASK|SPIKE>` — force a specific task type (skip classification)
- `--tracker <github|gitlab|jira|linear|clickup|none>` — force the target tracker (otherwise resolve it as in **Task tracker** below)

**If `--input` is provided:** acknowledge briefly and proceed to Step 2.

**If no input is provided:** use `AskUserQuestion` with:
- Header: "Create Task"
- Question: "Describe the task, bug, or idea you want to capture. You can paste a client message, a rough note, or a voice transcription — I'll handle the formatting."

---

## Step 2 — Classify the Task Type

If `--type` was explicitly provided, use that type and skip classification.

Otherwise, analyze the raw input and classify it into one of the 5 types using these rules:

| Type | When to use |
|---|---|
| `[US]` | Describes a new feature or capability from a user's perspective. Focus is on what the user wants to achieve. |
| `[BUG]` | Describes something that is broken, behaves unexpectedly, or produces an error. |
| `[IMP]` | Describes an improvement, change, or redesign of an existing feature. Not a new feature and not a bug. |
| `[TASK]` | Describes internal technical work: refactoring, infrastructure, tooling, migrations, configuration. No user-facing story. |
| `[SPIKE]` | Describes an investigation or research effort needed before committing to implementation. Centers on a specific question. |

If the input clearly maps to one type, proceed silently.

If the input is ambiguous between two types (e.g., IMP vs US), state your classification and reasoning in one line before continuing:
> "I'm classifying this as `[IMP]` because it modifies an existing feature rather than introducing new functionality."

---

## Step 3 — Read the Corresponding Template

Based on the classified type, read the template file:

| Type | Template file |
|---|---|
| `[US]` | `templates/tasks/us_task_template.md` |
| `[BUG]` | `templates/tasks/bug_task_template.md` |
| `[IMP]` | `templates/tasks/imp_task_template.md` |
| `[TASK]` | `templates/tasks/task_task_template.md` |
| `[SPIKE]` | `templates/tasks/spike_task_template.md` |

Use the `Read` tool to load the template. This is the exact structure that must be used — do not invent or remove sections.

---

## Step 4 — Fill Out the Template

Populate every field in the template using only information present in the input. Apply the master prompt rules strictly:

- **Required fields:** must be filled. If the input does not provide enough information, mark the field with `⚠ MISSING: [description of what's missing]` — never leave a required field blank or invent content.
- **Optional fields:** fill them only if the input contains relevant information. If there is nothing to say, omit the entire optional section from the output.
- **AC criteria:** write each criterion as a functional, testable statement a QA engineer can verify independently.
- **"Summary":** always include this section at the end. Summarize in 3 lines max: what to do, why it matters, and how to confirm it's done.
- **Open questions:** if the input is ambiguous about scope, add an "Open Questions" section at the end listing each uncertainty as a numbered question.

Produce the fully filled-out ticket as a markdown block. The first heading is the ticket title; everything below it is the ticket body, which renders unchanged as a GitHub/GitLab issue, a Jira/Linear description, or a ClickUp description.

---

## Step 5 — Confirm with User

Resolve the target tracker (see **Task tracker** below) before this step so the question names it.

Present the filled-out ticket to the user and ask:

> "Here is the ticket I'm going to create in <tracker, or "a local task file">. Does this look correct? Let me know if you'd like any changes before I create it."

Incorporate any requested changes. Repeat if necessary until the user confirms.

---

## Task tracker

ShipFrame is tracker-agnostic and never requires a tracker. Resolve it once per session (canonical reference: `docs/trackers.md` in the ShipFrame repo):

1. **Explicit:** the user names a tracker, or the project profile (`.shipframe/profile.md`, `shipframe.profile.md`) or `AGENTS.md` declares `tracker: github | gitlab | jira | linear | clickup | none` (optional `tracker_project:` such as `owner/repo`, a Jira project key, a Linear team key, or a ClickUp list ID).
2. **Auto-detect**, in order: the ticket reference shape (GitHub issue URL, `#123`, or `owner/repo#123` → GitHub; `/-/issues/` URL → GitLab; `*.atlassian.net/browse/ABC-123` → Jira; `linear.app/.../ABC-123` → Linear; `app.clickup.com/t/<id>` or `CU-<id>` → ClickUp; bare `ABC-123` → Jira or Linear, whichever has tools connected); connected MCP tools (`mcp__github__*`, `mcp__gitlab__*`, Jira/Atlassian, `mcp__linear__*`, `mcp__clickup__*`); an authenticated `gh` or `glab` CLI; the `origin` remote host. With nothing else to go on, a GitHub remote plus a working `gh` means GitHub Issues (the default).
3. **Fallback `none`:** work from the pasted description and keep new tickets in `.shipframe/tasks/<slug>.md`. If a chosen tracker's tools are missing or fail, say so once and continue with `none`. Never block or nag about connecting a tracker.

---

## Step 6 — Select the Target Container

Skip this step if the user or the project profile (`tracker_project:`) already names the target.

| Tracker | Target | How to find it |
|---|---|---|
| GitHub | repository | `origin` remote (`OWNER/REPO`) |
| GitLab | project | `origin` remote (`group/project`) |
| Jira | project key (and issue type) | Jira/Atlassian MCP project listing; ask if several |
| Linear | team | Linear MCP team listing; ask if several |
| ClickUp | list | `mcp__clickup__clickup_get_workspace_hierarchy`, then ask "Which ClickUp list should I create this ticket in?" |
| none | file | `.shipframe/tasks/<slug>.md` |

---

## Step 7 — Create the Ticket

Create it with the resolved tracker. The body must contain the complete filled-out template — all sections in order, exactly as confirmed in Step 5. Do not truncate, summarize, or omit any section. Write the body to a temporary file first when using a CLI.

| Tracker | Create |
|---|---|
| GitHub | `gh issue create --title "<ticket title>" --body-file <body.md>` (add `--label` only for labels that already exist), or `mcp__github__issue_write { method: "create", owner, repo, title, body }` |
| GitLab | `glab issue create --title "<ticket title>" --description "$(cat <body.md>)"` or GitLab MCP |
| Jira | Jira/Atlassian MCP create-issue tool with the project key, summary = title, description = body |
| Linear | Linear MCP create-issue tool with the team, title, and description = body |
| ClickUp | `mcp__clickup__clickup_create_task { list_id: "<list id>", name: "<ticket title>", description: "<body>" }` |
| none | Write the title as an H1 plus the body to `.shipframe/tasks/<slug>.md` |

Extract the ticket URL (or the local file path). If creation fails, show the error once, save the ticket to `.shipframe/tasks/<slug>.md` instead, and report that fallback.

---

## Step 8 — Report

Output the result in this exact format:

```
✅ Task successfully created in <tracker or "local task file">.

Type:   <[US] | [BUG] | [IMP] | [TASK] | [SPIKE]>
Title:  <task title>
URL:    <ticket url or local file path>
```

If any required fields were marked with `⚠ MISSING:`, include a reminder:

```
⚠ Incomplete fields: some required fields could not be filled with the available information.
  Review the ticket and complete the fields marked with ⚠ MISSING before assigning it.
```
