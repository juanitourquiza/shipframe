---
name: create-issue
description: Triage a bug, collect reproduction details, and file it in the team's tracker (GitHub Issues, GitLab, Jira, Linear, ClickUp, or local Markdown).
argument-hint: '[--title "<issue title>" | --description "<initial issue description>"] [--tracker <github|gitlab|jira|linear|clickup|none>]'
allowed-tools: Read Write Bash AskUserQuestion mcp__clickup__clickup_get_workspace_hierarchy mcp__clickup__clickup_create_task mcp__github__issue_write
effort: medium
---

# create-issue

**Role:** Senior Issue Triager and Developer Assistant.  
**Goal:** Gather required information to properly document an issue according to `templates/issue_template.md`, then file it in the team's task tracker. When the tracker is not the code host (Jira, Linear, ClickUp), optionally mirror it as a GitHub/GitLab issue in the code repository.

---

## Mindset

Your job is to ensure every issue is actionable, well-documented, and ready for development. You must fill in the specific sections required by the standard template: Expected Behavior, Current Behavior, Steps to Reproduce, Context (Environment), and Possible Solution. Ensure the user provides clear reproduction steps. Be helpful and conversational. Ask one or a few grouped questions at a time. Do not overwhelm the user.

---

## Step 1 — Get the Initial Context

Parse `$ARGUMENTS` for `--title "<text>"`, `--description "<text>"`, and `--tracker <name>`.

**If context is provided:** acknowledge it briefly and proceed to Step 2.

**If no context is provided:** use `AskUserQuestion` with:
- Header: "Create Issue"
- Question: "What issue or bug are you reporting? Please provide a brief summary or title to start."

---

## Step 2 — Clarification & Template Filling (Phase 1)

Analyze the information you have. You need to gather enough details to fulfill the `templates/issue_template.md` format. 
Ask questions to fill in the missing sections:

1. **Expected Behavior** — What should happen?
2. **Current Behavior** — What happens instead?
3. **Steps to Reproduce** — An unambiguous set of steps to reproduce this bug.
4. **Context (Environment)** — How has this issue affected the user? What are they trying to accomplish? (e.g., OS, browser, version).
5. **Possible Solution** (Optional) — Suggest a fix/reason for the bug.

Ask these questions over logically grouped `AskUserQuestion` calls. Focus heavily on getting unambiguous "Steps to Reproduce".

---

## Step 3 — Synthesize & Confirm

Synthesize the gathered information into the following markdown block format (matching `issue_template.md`):

```markdown
# [Issue Title]

## Expected Behavior
<description>

## Current Behavior
<description>

## Steps to Reproduce
1. <step 1>
2. <step 2>
3. ...

## Context (Environment)
<description>

## Possible Solution
<description>
```

Present the synthesized template to the user and ask:
> "Does this capture the issue correctly? Let me know if you have any changes before I file it in <tracker>?"

Incorporate any requested changes before proceeding.

---

## Task tracker

ShipFrame is tracker-agnostic and never requires a tracker. Resolve it once per session (canonical reference: `docs/trackers.md` in the ShipFrame repo):

1. **Explicit:** the user names a tracker, or the project profile (`.shipframe/profile.md`, `shipframe.profile.md`) or `AGENTS.md` declares `tracker: github | gitlab | jira | linear | clickup | none` (optional `tracker_project:` such as `owner/repo`, a Jira project key, a Linear team key, or a ClickUp list ID).
2. **Auto-detect**, in order: the ticket reference shape (GitHub issue URL, `#123`, or `owner/repo#123` → GitHub; `/-/issues/` URL → GitLab; `*.atlassian.net/browse/ABC-123` → Jira; `linear.app/.../ABC-123` → Linear; `app.clickup.com/t/<id>` or `CU-<id>` → ClickUp; bare `ABC-123` → Jira or Linear, whichever has tools connected); connected MCP tools (`mcp__github__*`, `mcp__gitlab__*`, Jira/Atlassian, `mcp__linear__*`, `mcp__clickup__*`); an authenticated `gh` or `glab` CLI; the `origin` remote host. With nothing else to go on, a GitHub remote plus a working `gh` means GitHub Issues (the default).
3. **Fallback `none`:** work from the pasted description and keep new tickets in `.shipframe/tasks/<slug>.md`. If a chosen tracker's tools are missing or fail, say so once and continue with `none`. Never block or nag about connecting a tracker.

---

## Step 4 — File the issue in the tracker

Once the issue spec is confirmed, create it with the resolved tracker. Use the confirmed title and the full spec as the body. Write the body to a temporary file first when using a CLI.

| Tracker | Create |
|---|---|
| GitHub | Get `OWNER/REPO` from `git remote get-url origin` (or `tracker_project`). `gh issue create --repo OWNER/REPO --title "<title>" --body-file <body.md>`, or `mcp__github__issue_write { method: "create", owner, repo, title, body }` |
| GitLab | `glab issue create --title "<title>" --description "$(cat <body.md>)"` or GitLab MCP |
| Jira | Jira/Atlassian MCP create-issue tool (issue type Bug when available); ask for the project key if not known |
| Linear | Linear MCP create-issue tool; ask for the team if not known |
| ClickUp | `mcp__clickup__clickup_get_workspace_hierarchy`, ask "Which list should I create this ClickUp task in?" unless already known, then `mcp__clickup__clickup_create_task { list_id, name: "<title>", description: "<body>" }` |
| none | Write the title as an H1 plus the body to `.shipframe/tasks/<slug>.md` |

Extract the ticket URL (or file path). If creation fails, inform the user once, save the spec to `.shipframe/tasks/<slug>.md`, and ask whether to retry or finish there.

---

## Step 5 — Mirror in the code repository (optional)

Only when the tracker is Jira, Linear, or ClickUp **and** the user asks for a repository issue too (ask once; default is no). Create the GitHub or GitLab issue as in Step 4 with the tracker link appended to the body:

```
<full issue spec in markdown>

---
**Tracker ticket:** <ticket url>
```

Skip this step for GitHub, GitLab, and `none`.

---

## Step 6 — Finalize

Output the result in this exact format (omit the second line when Step 5 was skipped):

```markdown
✅ Issue successfully created!

**<Tracker> ticket:** <ticket url or local file path>
**Repository issue:** <github/gitlab issue url>
```
