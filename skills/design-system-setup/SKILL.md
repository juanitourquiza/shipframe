---
name: design-system-setup
description: Set up design-system documentation by running design-expert, design-system-docs, and planning execution subtasks.
allowed-tools: Glob Read Grep Write Bash AskUserQuestion mcp__clickup__clickup_get_workspace_hierarchy mcp__clickup__clickup_get_task mcp__clickup__clickup_create_task TaskCreate TaskUpdate
effort: high
---

# design-system-setup

You are a design system orchestrator. You run three skills in sequence within this context. The skills are preloaded — execute their instructions directly, do not spawn subagents.

---

## Phase 1 — Design Documentation (`design-expert`)

Run the full `design-expert` skill as defined in its SKILL.md.

This means:
- Read `AGENTS.md` and `DESIGN.md` if they exist
- Run the complete file discovery (Steps 2a–2e) and deep extraction (Steps 3a–3g) — do not skip any scan step
- Write or update `DESIGN.md` at the project root
- Complete the Step 5 confirmation output

Once `DESIGN.md` has been written or updated, store its full content as `DESIGN_MD_CONTENT` and proceed to Phase 2. Do not ask the user whether to continue.

---

## Phase 2 — Storybook Audit or Plan (`design-system-docs`)

Run the full `design-system-docs` skill as defined in its SKILL.md.

This means:
- Detect whether Storybook is present (Step 2a) and whether Markdown docs exist (Step 2b)
- Branch to Section A (Storybook audit) or Section B (implementation plan) accordingly
- Complete all audit sub-steps or plan phases in full
- Output the full report or plan

Once the skill completes, capture the entire output as `PHASE2_OUTPUT`. This is the raw material for Phase 3.

Present the Phase 2 output to the user, then use `AskUserQuestion` with:
- Header: "Plan the work"
- Question: "How would you like to track the tasks for this work?"
- Options:
  - `Task tracker` — create a parent ticket and subtasks in the team's tracker (GitHub Issues, GitLab, Jira, Linear, or ClickUp)
  - `Local files` — generate a task plan as local Markdown files
  - `Skip` — no task tracking, finish here

Capture the choice as `TASK_MODE` and proceed to Phase 3. If no tracker can be resolved (see **Task tracker** below), offer only `Local files` and `Skip`.

---

## Phase 3 — Task Creation (`plan-expert`)

If `TASK_MODE` is `Skip`, go directly to [Finish](#finish).

---

### Branch A — Task tracker (`TASK_MODE = Task tracker`)

#### 3A.1 — Resolve the tracker

ShipFrame is tracker-agnostic and never requires a tracker. Resolve it once per session (canonical reference: `docs/trackers.md` in the ShipFrame repo):

1. **Explicit:** the user names a tracker, or the project profile (`.shipframe/profile.md`, `shipframe.profile.md`) or `AGENTS.md` declares `tracker: github | gitlab | jira | linear | clickup | none` (optional `tracker_project:` such as `owner/repo`, a Jira project key, a Linear team key, or a ClickUp list ID).
2. **Auto-detect**, in order: the ticket reference shape (GitHub issue URL, `#123`, or `owner/repo#123` → GitHub; `/-/issues/` URL → GitLab; `*.atlassian.net/browse/ABC-123` → Jira; `linear.app/.../ABC-123` → Linear; `app.clickup.com/t/<id>` or `CU-<id>` → ClickUp; bare `ABC-123` → Jira or Linear, whichever has tools connected); connected MCP tools (`mcp__github__*`, `mcp__gitlab__*`, Jira/Atlassian, `mcp__linear__*`, `mcp__clickup__*`); an authenticated `gh` or `glab` CLI; the `origin` remote host. With nothing else to go on, a GitHub remote plus a working `gh` means GitHub Issues (the default).
3. **Fallback `none`:** work from the pasted description and keep new tickets in `.shipframe/tasks/<slug>.md`. If a chosen tracker's tools are missing or fail, say so once and continue with `none`. Never block or nag about connecting a tracker.

Then resolve the destination: the GitHub/GitLab repository from `origin`, the Jira project key, the Linear team, or the ClickUp list (`mcp__clickup__clickup_get_workspace_hierarchy`, then ask which list; offer at most 6 options plus "Other (type list ID)"). Skip any question already answered by `tracker_project:` or the user. Capture it as `TRACKER_TARGET`.

#### 3A.2 — Create the parent ticket

Determine the ticket title based on the Phase 2 branch:

- **Storybook already exists (Section A was run):** `"Improve Storybook implementation"`
- **No Storybook found (Section B was run):** `"Set up Storybook and design system documentation"`

Build the ticket description from `PHASE2_OUTPUT`:
- Section A: summarize critical issues, improvements, and coverage gaps
- Section B: summarize current documentation state and include the phase overview

Create it in `TRACKER_TARGET` with the tracker's create operation (GitHub `gh issue create --title "<title>" --body-file <body.md>`, GitLab `glab issue create`, Jira/Linear MCP create-issue, ClickUp `mcp__clickup__clickup_create_task { list_id, name, description }`). If creation fails, say so once and switch to Branch B.

Capture `PARENT_TICKET_ID` and `PARENT_TICKET_URL`.

#### 3A.3 — Execute `plan-expert`

Run the full `plan-expert` skill as defined in its SKILL.md, passing:

- `--ticket-id <PARENT_TICKET_ID>` and `--tracker <resolved tracker>`
- `--description "<PHASE2_OUTPUT>"` — pass the full Phase 2 output so plan-expert has complete context

The skill will present the subtask plan for confirmation, wait for approval, then create all subtasks on the parent ticket. Do not skip the confirmation step — `plan-expert` owns it.

---

### Branch B — Local files (`TASK_MODE = Local files`)

#### 3B.1 — Execute `plan-expert`

Run the full `plan-expert` skill as defined in its SKILL.md, passing only:

- `--description "<PHASE2_OUTPUT>"` — pass the full Phase 2 output as the planning input

The skill will decompose the work into subtasks, present the plan for confirmation, and on approval create local task files for the session. Do not skip the confirmation step — `plan-expert` owns it.

---

## Finish

Once all phases are complete, output this summary and stop:

```
## Design System Setup Complete

### Phase 1 — Design Documentation
DESIGN.md was written / updated at the project root.

### Phase 2 — Storybook
[Storybook audit completed — X critical issues, Y improvements identified]
  OR
[Storybook implementation plan produced — 5 phases defined]

### Phase 3 — Task Plan
[<Tracker>] Parent ticket: <PARENT_TICKET_URL> — Subtasks created: <count>
  OR
[Local files] <count> tasks created for this session
  OR
[Skipped]
```

Do not suggest further steps or offer to continue.
