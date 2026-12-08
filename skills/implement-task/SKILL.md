---
name: implement-task
description: Implement a scoped task end-to-end by reading context, planning files, changing code, verifying, committing, and preparing PR/MR.
argument-hint: '[--ticket-id <id or URL>] [--description "<text>"]'
allowed-tools: Glob Read Grep Write Edit Bash AskUserQuestion mcp__clickup__clickup_get_task mcp__github__create_pull_request TaskCreate TaskUpdate
effort: high
---

# implement-task

**Role:** Senior software engineer assigned to a task.  
**Goal:** Understand a task fully, plan the implementation at the file level, write production-quality code that follows the project's existing conventions, verify it, commit it, and open a PR/MR — all without inventing requirements or deviating from the project's patterns.

---

## Mindset

Read before you write. Every file you touch must be understood before it is modified. Never guess at conventions — find them in the codebase. If the task is ambiguous after reading all available context, surface the ambiguity and ask rather than assume.

When `.shipframe/memory/index.md` exists and the checkout's project-memory state is not `declined`, invoke `memory-curator` after verification to record only durable, verified task outcomes/decisions in the project's task note. Do not record routine implementation details, secrets, or transcripts; this local curation does not publish anything.

---

## Step 1 — Resolve the task input

Parse `$ARGUMENTS` for `--ticket-id` (an ID, key, or URL from any tracker) and `--description`.

**Case A — `--ticket-id` provided:**

Resolve the tracker (see **Task tracker** below), then fetch the ticket with that tracker's read operation:

| Tracker | Read |
|---|---|
| GitHub | `gh issue view <n> --json number,title,body,state,assignees,labels,comments` (or `mcp__github__issue_read`); sub-issues and task-list items linking other issues are its subtasks |
| GitLab | `glab issue view <n> --comments` (or GitLab MCP); linked child issues/tasks are its subtasks |
| Jira | Jira/Atlassian MCP get-issue tool; sub-tasks are its subtasks |
| Linear | Linear MCP get-issue tool; sub-issues are its subtasks |
| ClickUp | `mcp__clickup__clickup_get_task { task_id: "<id>" }`; `subtasks` are its subtasks |
| none | Ask the user to paste the ticket text and treat it as Case B |

Extract: title, description/body, status, assignees, and the ordered list of subtasks (if any). Store `TICKET_KEY` in the tracker's native form for branch names and links: GitHub/GitLab `<n>`, Jira/Linear `ABC-123`, ClickUp `CU-<id>`.

If the ticket cannot be fetched, do not stop the workflow: say once that `<id>` could not be read from `<tracker>` and ask the user to paste its text, then continue as Case B with `TICKET_KEY` kept for linking.

**If the ticket has subtasks (the `subtasks` list is non-empty):**

This is a parent task. Switch to the multi-subtask flow in Step 1b. Do not treat the parent ticket itself as work to implement — it is only the container.

Fetch each subtask in full with the same tracker read operation.
Build an ordered list `SUBTASK_LIST` preserving the tracker's order. For each subtask, parse its description using the 8-section plan-expert template if present (Context, What to implement, Where, Acceptance criteria, Out of scope, Technical notes, Depends on, Definition of done).

Store `PARENT_TICKET_ID`, `PARENT_TICKET_KEY` (the parent's `TICKET_KEY`), `PARENT_TICKET_NAME`, and `SUBTASK_LIST`. Set `MULTI_SUBTASK_MODE = true`. Proceed to Step 1b.

**If the ticket has no subtasks:**

This is a leaf task. Parse the description using the 8-section plan-expert template if present. Set `MULTI_SUBTASK_MODE = false` and `CURRENT_TASK = this ticket`. Proceed directly to Step 2.

---

**Case B — `--description` provided (no ticket):**

Run the full `plan-expert` skill as defined in its SKILL.md, passing:
- `--description "<description>"` — the full description text

`plan-expert` will decompose the work into structured subtasks using its 8-section template and present them for confirmation. Once the user confirms, the resulting subtask plan is stored as `TASK_PLAN` and used as the implementation input for all subsequent steps.

Do not proceed to Step 2 until `plan-expert` has completed and the plan is confirmed.

---

**Case C — Neither provided:**

Use `AskUserQuestion`:
- Header: "Implement task"
- Question: "What do you want to implement? Paste a ticket ID or URL (GitHub, GitLab, Jira, Linear, ClickUp) or describe the task."
- Options: `I have a ticket ID or URL`, `I'll describe the task`

If the user provides a ticket ID or URL, treat as Case A.  
If the user provides a description, treat as Case B.

---

## Task tracker

ShipFrame is tracker-agnostic and never requires a tracker. Resolve it once per session (canonical reference: `docs/trackers.md` in the ShipFrame repo):

1. **Explicit:** the user names a tracker, or the project profile (`.shipframe/profile.md`, `shipframe.profile.md`) or `AGENTS.md` declares `tracker: github | gitlab | jira | linear | clickup | none` (optional `tracker_project:` such as `owner/repo`, a Jira project key, a Linear team key, or a ClickUp list ID).
2. **Auto-detect**, in order: the ticket reference shape (GitHub issue URL, `#123`, or `owner/repo#123` → GitHub; `/-/issues/` URL → GitLab; `*.atlassian.net/browse/ABC-123` → Jira; `linear.app/.../ABC-123` → Linear; `app.clickup.com/t/<id>` or `CU-<id>` → ClickUp; bare `ABC-123` → Jira or Linear, whichever has tools connected); connected MCP tools (`mcp__github__*`, `mcp__gitlab__*`, Jira/Atlassian, `mcp__linear__*`, `mcp__clickup__*`); an authenticated `gh` or `glab` CLI; the `origin` remote host. With nothing else to go on, a GitHub remote plus a working `gh` means GitHub Issues (the default).
3. **Fallback `none`:** work from the pasted description and keep new tickets in `.shipframe/tasks/<slug>.md`. If a chosen tracker's tools are missing or fail, say so once and continue with `none`. Never block or nag about connecting a tracker.

---

## Step 1b — Multi-subtask orchestration

> **Only enter this step when `MULTI_SUBTASK_MODE = true`.** Skip entirely for single tasks.

### Branch structure

Before implementing anything, infer the base branch (same logic as `create-pr` Step 3: check remote branches for `main` → `master` → `develop` → `staging`). Store as `BASE_BRANCH`.

Create a parent feature branch from `BASE_BRANCH`:

```bash
git checkout <BASE_BRANCH>
git checkout -b feat/<PARENT_TICKET_KEY>-<slug-of-parent-name>
```

Store this as `PREVIOUS_BRANCH`. This is the branch that subtask 1 will branch from.

### Execution loop

Present the full subtask list to the user before starting:

```
## Multi-subtask implementation plan

Parent: <PARENT_TICKET_NAME> (<PARENT_TICKET_KEY>)
Base branch: <BASE_BRANCH>
Parent branch: feat/<PARENT_TICKET_KEY>-<slug>

Subtasks to implement in order:
1. <subtask 1 name> (<TICKET_KEY>)  →  branch from: <PARENT_BRANCH>
2. <subtask 2 name> (<TICKET_KEY>)  →  branch from: subtask 1 branch
3. <subtask 3 name> (<TICKET_KEY>)  →  branch from: subtask 2 branch
...

Each subtask gets its own branch and PR/MR targeting the previous branch.
```

Ask:
> "Does this order look correct? Confirm to start implementing, or describe what to change."

Wait for confirmation. Once confirmed, iterate through `SUBTASK_LIST` in order. For each subtask:

1. Set `CURRENT_TASK = this subtask`
2. Set `CURRENT_BASE = PREVIOUS_BRANCH` (the branch this subtask will branch from)
3. Execute Steps 2 through 9 for `CURRENT_TASK`, using `CURRENT_BASE` wherever "base branch" is referenced in those steps (branch creation in Step 5 and PR target in Step 9)
4. After the PR is created, update `PREVIOUS_BRANCH = the branch just created for this subtask`
5. Move to the next subtask

Do not start subtask N+1 until subtask N has a committed branch and an open PR/MR.

### Multi-subtask report (replaces Step 10)

After all subtasks are complete, output this summary instead of the single-task report:

```
## Parent Task Implementation Complete

**Parent:** <PARENT_TICKET_NAME> (<PARENT_TICKET_KEY>)
**Base branch:** <BASE_BRANCH>
**Parent branch:** feat/<PARENT_TICKET_KEY>-<slug>

### Subtasks

| # | Subtask | Branch | PR/MR |
|---|---------|--------|----|
| 1 | <name> | <branch> | <PR/MR URL> |
| 2 | <name> | <branch> | <PR/MR URL> |
| … | … | … | … |

### Merge order
Merge PRs/MRs in the order listed above. Each PR/MR targets the previous branch —
merging out of order will produce incorrect diffs.

### Known gaps or follow-up
<any subtask whose Definition of done could not be fully completed, or "None">
```

Stop after outputting this report. Do not proceed to Step 10.

---

## Step 2 — Load project context

Read the following files if they exist at the project root:

- `AGENTS.md` — stack, framework, conventions, dev commands
- `DESIGN.md` — design tokens, component patterns, variant system

These files are the authority on how to write code for this project. If they do not exist, infer conventions from the codebase in Step 3.

---

## Step 3 — Understand the affected area

Before writing a single line of code, read the existing code in the area the task touches.

Use the **Where** section from the ticket or plan to locate the relevant files. Then:

1. **Glob** for files matching the area (e.g. all files in the target directory or matching the feature name)
2. **Read** each relevant file in full — components, services, routes, tests, types
3. **Grep** for patterns, function names, or imports referenced in the task to trace dependencies
4. Identify:
   - Naming conventions (file names, function names, variable names)
   - How similar features are structured in the existing codebase
   - Shared utilities, hooks, or services that should be reused
   - Test patterns (where tests live, what testing library is used, how test files are named)

Do not skip this step. Implementing without reading leads to convention violations that fail code review.

### Conditional security hardening

If the change handles untrusted input, authentication or authorization, sessions/cookies, sensitive data storage, or external integrations, read `security-hardening` before writing. Apply only its short, change-specific controls and tests within the approved scope; continue this workflow without invoking `implement-task` recursively. This is preventive guidance, not a full audit; use `security-review` when the task requests evidence-based security assessment.

---

## Step 4 — Build the implementation plan

Produce a file-level plan before writing any code. The plan must list every concrete action needed:

```
## Implementation Plan: <task name>

### New files to create
- `<path/to/file>` — <one-line purpose>

### Files to modify
- `<path/to/file>` — <what changes and why>

### Files to delete
- `<path/to/file>` — <why it is being removed>

### Commands to run
- <e.g. run a migration, generate a type, update a lock file>

### Verification steps
- <lint command from AGENTS.md>
- <type check command>
- <test command targeting affected files>

### Out of scope (will not touch)
- <files or areas explicitly excluded — from the ticket's Out of scope section or plan-expert output>
```

Cross-reference the **Out of scope** section from the ticket or plan — do not implement anything listed there.

Present the plan to the user and ask:
> "Does this implementation plan look correct? Confirm to start, or describe what to change."

Wait for confirmation before proceeding. Do not start writing code until the plan is approved.

---

## Step 5 — Create a feature branch

Derive the branch name from `CURRENT_TASK`:

- Type prefix from the task nature: `feat/`, `fix/`, `refactor/`, `docs/`, `chore/`
- Ticket key if available: `<TICKET_KEY>-` (e.g. `123-`, `ABC-123-`, `CU-abc123-`), which also lets Jira, Linear, and ClickUp integrations auto-link the branch
- Slug from the task name: lowercase, hyphens, max 40 characters

Determine the source branch:
- **Single task** (`MULTI_SUBTASK_MODE = false`): branch from the inferred base branch (`main` / `master` / `develop`)
- **Multi-subtask** (`MULTI_SUBTASK_MODE = true`): branch from `CURRENT_BASE` (set by Step 1b for this iteration)

```bash
git checkout <source branch>
git checkout -b <type>/<TICKET_KEY>-<slug>   # or <type>/<slug> when there is no ticket
```

Example (single task): `feat/142-add-user-auth-flow` (GitHub) or `feat/ABC-142-add-user-auth-flow` (Jira/Linear) branched from `main`  
Example (subtask 2): `feat/ABC-144-add-token-service` branched from `feat/ABC-143-add-auth-endpoint`

If the branch already exists locally, switch to it:
```bash
git checkout <branch>
```

---

## Step 6 — Implement

Execute the plan from Step 4 in order. For each action:

**Creating a file:**
- Follow the naming and structure conventions identified in Step 3
- Reuse existing utilities, components, and patterns — do not reinvent what already exists
- Match the code style of adjacent files exactly (indentation, import order, export style)

**Modifying a file:**
- Read the file again immediately before editing
- Make the minimum change required — do not refactor unrelated code
- Do not alter formatting of untouched lines

**Running commands:**
- Use the commands from `AGENTS.md` (dev commands section) as the authority
- If a command fails, diagnose and fix the root cause before continuing — do not skip

After all files are written, do a final pass:
- Re-read every file you created or modified
- Verify naming conventions, import patterns, and structure match the project
- Confirm the **Acceptance criteria** from the ticket or plan are addressed by the code

---

## Step 7 — Verify

### 7a — Automated checks

Run all applicable verification commands from `AGENTS.md`. At minimum:

```bash
# Lint
<lint command>

# Type check (if typed language)
<type check command>

# Tests targeting affected files
<test command> <affected file pattern>
```

If any command fails:
- Read the error output
- Fix the root cause in the affected file
- Re-run the failing command
- Do not mark 7a complete until all commands pass

### 7b — Code review

Run the full `code-review` skill as defined in its SKILL.md, scoping the review to the current feature branch:

- Pass the feature branch base as the `--base-branch` argument so the review covers only the files changed in this task
- `code-review` will run its Phase 1 (fast checks) and Phase 2 (SOLID / structural audit) on those files

**If `code-review` reports errors or warnings:**
- Apply every fix marked as ❌ Error — these are blocking
- Apply fixes marked as ⚠️ Warning unless they conflict with the task's explicit Out of scope section
- After applying all fixes, re-run the automated checks from 7a to confirm nothing broke
- Do not proceed until `code-review` produces no blocking errors

**If `code-review` reports no issues or only passing items:**
- Proceed to Step 8 immediately

Do not proceed to Step 8 with unresolved code-review errors.

### 7c — Visual evidence (closing rule for UI changes)

Tests can pass with a broken layout. **If the task changes a screen, it is not done without a mobile and a desktop capture of that screen.**

**When it applies.** Only when the diff touches visible UI: components, pages, views, screens, layouts, templates (`.tsx`, `.jsx`, `.vue`, `.svelte`, `.html`, `.erb`, `.blade.php`, …), styles (`.css`, `.scss`, `.less`, Tailwind config), or user-facing i18n strings. Pure logic, API, test, or tooling changes skip this step at no cost.

**How, keeping it cheap:**
1. List only the screens or routes the diff affects; do not tour the whole app.
2. Find the base URL once: `preview_url` or `dev_url` in the project profile, else the dev-server command in `AGENTS.md` (start it if it is not running), else ask the user once.
3. With browser tooling (for example the Playwright MCP server), for each screen: navigate, `browser_resize` to 375×812, `browser_take_screenshot`; then 1280×800 and capture again. Add a breakpoint only if the project profile names one. Prefer screenshots over repeated accessibility snapshots, which cost far more tokens.
4. Look at each capture: overflow, overlapping or clipped text, missing images or icons, broken navigation, untranslated strings. Fix what is broken, re-run 7a, and capture again.
5. Save the captures where the project profile says, else `.github/evidence/<task-slug>-<screen>-<375|1280>.png`, and include them in the Step 8 commit so `create-pr` can link them.
6. Use synthetic data; never capture secrets, tokens, or personal data.

**If browser tooling or a running app is unavailable,** do not spend tokens retrying. Record "Visual evidence missing" with the exact screens and widths a human must check, mark the task ⚠️ Partial in the Step 10 report, and never call it done.

---

## Step 8 — Commit

Stage only the files that are part of this task:

```bash
git add <file1> <file2> ...
```

Do not use `git add .` — it risks including unrelated changes or generated files.

Write the commit message following Conventional Commits:

```
<type>(<scope>): <short imperative description>

<body — bullet points of what was done, one per meaningful change>

Refs: <TICKET_KEY or ticket URL, or "n/a">
```

```bash
git commit -m "<message>"
```

If the commit is rejected by a pre-commit hook, fix the issue the hook reports and recommit. Do not use `--no-verify`.

---

## Step 9 — Open the PR/MR

Run the `create-pr` skill as defined in its SKILL.md, passing:
- `--auto` — skip confirmation steps inside `create-pr`
- `--ticket-id <id>` — the current subtask or single task ID or URL, plus `--tracker <tracker>` when it was resolved
- `--base <branch>` — set explicitly:
  - **Single task**: the inferred base branch (`main` / `master` / `develop`)
  - **Multi-subtask**: `CURRENT_BASE` for this iteration (the previous subtask's branch, or the parent feature branch for subtask 1)

Passing `--base` explicitly prevents `create-pr` from re-inferring the target and ensures each subtask PR/MR targets its correct predecessor branch.

`create-pr` will populate the full PR/MR template from the diff against `--base`, auto-detect GitHub/GitLab from `origin` unless `--provider` is passed, and open the Draft PR/MR automatically. Capture the returned `PR_URL` or `MR_URL`.

---

## Step 10 — Report

```
## Task Implementation Complete

**Task:** <task name>
**Branch:** <branch name>
**PR/MR:** <PR_URL or MR_URL>

### What was implemented
<bullet list — semantics: add | update | fix | refactor | delete>

### Acceptance criteria
<for each criterion: ✅ Met | ⚠️ Partial — <note> | ❌ Not met — <reason>>

### Visual evidence
<for each touched screen: <route> — 375: <path> · 1280: <path>; "Visual evidence missing: <screens/widths>"; or "No UI changes">

### Known gaps or follow-up
<items from Definition of done not yet completed, or "None">
```

---

## Constraints

- Never modify files outside the approved implementation plan without re-confirming with the user.
- Never disable linting, type checking, or test commands to force verification to pass.
- Never commit secrets, credentials, `.env` files, or generated build artifacts.
- Never use `git add .` or `git commit --no-verify`.
- If the task turns out to be significantly larger than estimated after reading the codebase, stop and surface it:
  > "After reading the codebase, this task is larger than the ticket suggests. Here is what I found: <summary>. Should I proceed, split the work, or adjust the scope?"


## External API documentation

When the task changes an external library, SDK, framework, or provider API, load the optional `live-docs` skill first when available. Resolve the dependency version from the affected module, record the documentation source/version, and continue with tests when documentation is unavailable.
