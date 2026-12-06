---
name: plan-expert
description: Plan a ticket or task into ordered subtasks with context, acceptance criteria, out-of-scope, and done definition.
argument-hint: '[--ticket-id <id or URL>] [--description "<text>"] [--tracker <github|gitlab|jira|linear|clickup|none>]'
allowed-tools: Read Grep Glob Write Bash AskUserQuestion mcp__clickup__clickup_get_task mcp__clickup__clickup_create_task mcp__clickup__clickup_get_workspace_hierarchy mcp__github__issue_read mcp__github__issue_write TaskCreate TaskUpdate Skill
effort: medium
---

# plan-expert

**Role:** Senior Technical Project Planner.  
**Goal:** Decompose a task, ticket, or description into a precise, ordered, actionable execution plan with enough detail that any engineer on the team can pick up and implement each step independently.

---

## Usage

**Plan from a ticket (GitHub, GitLab, Jira, Linear, or ClickUp ID/URL):**
```
/plan-expert --ticket-id https://github.com/acme/web/issues/142
```

**Plan from a description:**
```
/plan-expert --description "Build a user authentication flow with email and OAuth"
```

**Plan from both (description overrides/extends the ticket):**
```
/plan-expert --ticket-id ABC-142 --description "Focus only on the backend part"
```

**Without arguments** — Claude will ask the user what to plan:
```
/plan-expert
```

---

## Step 1 — Resolve Input

Parse `$ARGUMENTS` to extract `--ticket-id`, `--description`, and `--tracker`. Resolve the tracker as described in **Task tracker** below.

**Case A — Neither argument provided:**  
Use `AskUserQuestion` with:
- Question: "What do you want to plan?"
- Header: "Plan Expert"
- Accept free-form text. Treat the answer as the `--description` input and continue to Step 2B.

**Case B — `--ticket-id` provided:**  
Fetch the ticket with the resolved tracker: GitHub `gh issue view <n> --json title,body,state,assignees,comments` (or `mcp__github__issue_read`), GitLab `glab issue view <n> --comments`, Jira/Linear via their MCP get-issue tool, ClickUp `mcp__clickup__clickup_get_task { task_id: "<id>" }`.
Extract:
- title
- description/body (may be markdown or plain text)
- status
- assignees
- existing subtasks / sub-issues (note them to avoid duplication)

If the ticket cannot be fetched (unknown tracker, missing tools, or an error), say so once and ask the user to paste the ticket text; continue as Case C with the ticket ID kept for linking. Do not stop.

**Case C — `--description` provided (no ticket):**  
Use the description text directly as the planning input. Skip to Step 2.

**Case D — Both provided:**  
Fetch the ticket as in Case B. Treat the `--description` as a scope modifier or focus area that overrides or narrows the ticket content for planning purposes. Note both sources when generating the plan.

---

## Task tracker

ShipFrame is tracker-agnostic and never requires a tracker. Resolve it once per session (canonical reference: `docs/trackers.md` in the ShipFrame repo):

1. **Explicit:** the user names a tracker, or the project profile (`.shipframe/profile.md`, `shipframe.profile.md`) or `AGENTS.md` declares `tracker: github | gitlab | jira | linear | clickup | none` (optional `tracker_project:` such as `owner/repo`, a Jira project key, a Linear team key, or a ClickUp list ID).
2. **Auto-detect**, in order: the ticket reference shape (GitHub issue URL, `#123`, or `owner/repo#123` → GitHub; `/-/issues/` URL → GitLab; `*.atlassian.net/browse/ABC-123` → Jira; `linear.app/.../ABC-123` → Linear; `app.clickup.com/t/<id>` or `CU-<id>` → ClickUp; bare `ABC-123` → Jira or Linear, whichever has tools connected); connected MCP tools (`mcp__github__*`, `mcp__gitlab__*`, Jira/Atlassian, `mcp__linear__*`, `mcp__clickup__*`); an authenticated `gh` or `glab` CLI; the `origin` remote host. With nothing else to go on, a GitHub remote plus a working `gh` means GitHub Issues (the default).
3. **Fallback `none`:** work from the pasted description and keep new tickets in `.shipframe/tasks/<slug>.md`. If a chosen tracker's tools are missing or fail, say so once and continue with `none`. Never block or nag about connecting a tracker.

---

## Step 2 — Analyze & Decompose

Read the resolved input (ticket content and/or description) carefully. Think as a senior engineer scoping a sprint ticket.

### 2.0 Establish codebase scope (REQUIRED — do this before anything else)

Explore the repository to determine what layers and technologies are actually present. Use `Glob`, `Grep`, and `Read` to inspect the project structure. Identify:

- **Project type** — Is this a frontend-only app, a backend API, a full-stack monorepo, a mobile app, a CLI tool, etc.?
- **Tech stack** — Languages, frameworks, and runtimes in use (e.g., React, Next.js, Node/Express, Django, Rails, etc.)
- **Layers present** — Which of the following actually exist in this repo: UI/components, API routes, database models, auth logic, infrastructure config, etc.

**Hard rule: you may only plan work that lives inside the codebase you are operating on.** If the task description implies work in a layer that does not exist in this repo (e.g., backend endpoints in a frontend-only project, database migrations in a UI library, mobile screens in a web app), do NOT plan those subtasks. Instead, flag them explicitly:

> ⚠️ Out of codebase scope: `<description of the work>` requires a `<layer>` that does not exist in this repository. This must be planned and executed in a separate project.

Do not assume a layer exists just because the task description mentions it. Verify in the actual code first.

### 2.1 Identify the goal

Summarize the objective in one sentence: what needs to be true when this is done?

### 2.2 Identify concerns

For each of the following areas, decide if it is relevant to this task. Only include areas that actually apply:

- **Backend / API** — endpoints, business logic, data models, migrations
- **Frontend / UI** — components, pages, routing, state management
- **Database** — schema changes, queries, indexes, seeds
- **Authentication / Authorization** — access control, roles, sessions
- **Integrations** — third-party APIs, webhooks, SDKs
- **Testing** — unit, integration, E2E
- **Infrastructure / DevOps** — deployment, env vars, CI/CD
- **Documentation** — README, inline docs, API docs
- **Security** — input validation, secrets, permissions
- **Performance** — caching, pagination, query optimization

### 2.3 Decompose into subtasks

Break the work into sequential subtasks. Each subtask must:
- Have a clear, imperative title starting with a verb (e.g., "Add `POST /auth/login` endpoint", "Write unit tests for TokenService")
- Be independently completable by one engineer
- Be scoped to a single concern — avoid "and" in the title
- Be populated using the **Subtask Template** defined in Step 3

Order subtasks from foundational to dependent (data layer → logic → API → UI → tests → docs).

Aim for 4–10 subtasks for most tasks. If the task is very large, note that it should be split into separate tickets after planning.

Every field in the template is required. If a field genuinely does not apply (e.g., "Out of scope" has nothing notable), write "N/A" — never omit the field.

---

## Step 3 — Output the Plan

> **MANDATORY TEMPLATE RULE**
> Every subtask — without exception — must be written using the template below.
> All 8 sections are required in every subtask, both in this preview and in what gets written to the tracker or local files.
> If a section has nothing to say, write `N/A`. Never skip, collapse, or summarize a section.

Present the full plan before taking any write actions:

```
## Plan: <task title or goal>

**Goal:** <one-sentence objective — what must be true when this is done>
**Scope:** <comma-separated concern areas from 2.2>
**Subtasks:** <count>

---

### Subtask 1 — <imperative title starting with a verb>

#### Context
<Why this subtask exists and how it fits the overall goal. One or two sentences.>

#### What to implement
<Detailed description of the work — no ambiguity. Use bullet points for multi-part work.>

#### Where
<Specific file paths, modules, or layers involved. If not inferable, write the closest known location.>

#### Acceptance criteria
- [ ] <Specific, testable criterion — written so a reviewer can verify it without asking questions>
- [ ] <Add as many criteria as needed>

#### Out of scope
<Explicitly list what this subtask must NOT do. If nothing notable, write "N/A".>

#### Depends on
<"Subtask N — <title>" for each blocker. If none, write "None".>

#### Technical notes
<Implementation hints, known edge cases, gotchas, or relevant prior art in the codebase. If nothing notable, write "N/A".>

#### Definition of done
- [ ] Implementation satisfies all acceptance criteria above
- [ ] Relevant unit or integration tests written and passing
- [ ] No new lint, type, or build errors introduced
- [ ] Code reviewed and approved by at least one teammate
- [ ] Any new public API or behavior is documented (inline or in relevant docs)

---

### Subtask 2 — <imperative title starting with a verb>

#### Context
<...>

#### What to implement
<...>

#### Where
<...>

#### Acceptance criteria
- [ ] <...>

#### Out of scope
<...>

#### Depends on
<...>

#### Technical notes
<...>

#### Definition of done
- [ ] Implementation satisfies all acceptance criteria above
- [ ] Relevant unit or integration tests written and passing
- [ ] No new lint, type, or build errors introduced
- [ ] Code reviewed and approved by at least one teammate
- [ ] Any new public API or behavior is documented (inline or in relevant docs)

---

(repeat the full template for every subsequent subtask)
```

After presenting the plan, ask:

> "Does this plan look correct? Should I proceed to create the subtasks?"

Wait for user confirmation before proceeding to Step 4.

---

## Step 4 — Write Subtasks

Each subtask's body must be the complete rendered template for that subtask exactly as presented in Step 3 — all 8 sections in order: Context, What to implement, Where, Acceptance criteria, Out of scope, Depends on, Technical notes, Definition of done. Do not abbreviate, merge, or omit any section. A task created without all 8 sections is invalid.

### Parent ticket

- **`--ticket-id` was provided (Case B or D):** the fetched ticket is the parent.
- **Only `--description` was provided (Case C):** create the parent first by delegating to `create-task`, which classifies the input, fills the template, confirms with the user, and creates it in the resolved tracker:

  ```
  /create-task --input "<planning description>" --tracker <resolved tracker>
  ```

  Capture `PARENT_TICKET_ID` and `PARENT_TICKET_URL` (or the local file path) from its output.

### Create subtasks in order (1 → N)

| Tracker | Subtask creation |
|---|---|
| GitHub | `gh issue create --title "<subtask title>" --body-file <body.md>` for each, then link them to the parent: add a task list (`- [ ] #<n>`) to the parent body with `gh issue edit <parent> --body-file <updated.md>`, or use sub-issues when the GitHub MCP exposes them |
| GitLab | `glab issue create` for each, then link to the parent (`glab issue update` description task list, or GitLab MCP linked items) |
| Jira | Jira/Atlassian MCP create-issue with issue type Sub-task and the parent key |
| Linear | Linear MCP create-issue with `parentId` set to the parent |
| ClickUp | Use the parent task's `list` as `list_id`; `mcp__clickup__clickup_create_task { list_id, name: "<subtask title>", description: "<body>", parent: "<parent id>" }` |
| none | Append each subtask as a `## Subtask N — <title>` section to the parent's `.shipframe/tasks/<slug>.md`, and also mirror them with `TaskCreate` for this session |

If any tracker call fails, stop calling the tracker, write the remaining subtasks to `.shipframe/tasks/<slug>.md`, and report which ones were created where.

After all subtasks are written, report:

```
## Subtasks Created

✅ Subtask 1 — <title> (<id, URL, or "local">)
✅ Subtask 2 — <title> (<id, URL, or "local">)
...

Parent ticket: <PARENT_TICKET_URL or local file path>
```

**Fallback (no tracker, or the user declines creating a parent ticket):** create local tasks using `TaskCreate` for each subtask, save the plan to `.shipframe/tasks/<slug>.md`, and report:

```
## Task List Created (local)

✅ Task 1 — <title>
✅ Task 2 — <title>
...

Saved to .shipframe/tasks/<slug>.md. To move it into a tracker later, run `/create-task` for the parent, then re-run `/plan-expert --ticket-id <id>`.
```

---

## Constraints

- **Every task written — to a tracker or locally — must use the mandatory 8-section template defined in Step 3. No exceptions. A task missing any section is incomplete and must not be created.**
- **Never plan work outside the codebase scope established in Step 2.0.** If a task implies work in a layer not present in this repository, flag it with `⚠️ Out of codebase scope:` and exclude it from the generated subtasks. Do not assume any layer exists without verifying it in the actual code.
- Do not invent technical details that cannot be inferred from the input. If a detail is ambiguous, note it explicitly in the subtask description as: `⚠️ Clarify: <question>`.
- Do not create subtasks for work that is already marked as done in the existing ticket subtasks.
- Do not skip the user confirmation step between Step 3 and Step 4.
- If the ticket is in a "done" or "closed" status, warn the user before proceeding: "This ticket appears to be already closed. Do you still want to create subtasks on it?"
