# Task trackers

ShipFrame works with whatever task tracker a team already uses. No tracker is required: every workflow that reads or writes tickets also works from a pasted description.

Supported adapters: **GitHub Issues** (default), **GitLab Issues**, **Jira**, **Linear**, **ClickUp**, and **none** (plain text plus a local Markdown task file).

Because skills are installed individually, `create-task`, `create-issue`, `implement-task`, `plan-expert`, and `design-system-setup` each carry a compact copy of the resolution rules below (a `Task tracker` section); `create-pr`, `feature-discovery`, and `planning-features` defer to them. This file is the canonical reference; keep those copies consistent with it.

## Resolution order

Resolve the tracker once per session and reuse the answer.

1. **Explicit choice.** The user names a tracker ("create it in Jira") or the project declares one. ShipFrame reads the project profile (`shipframe.profile.md`, `.shipframe/profile.md`, `.shipframe/project-profile.md`, then `AGENTS.md`; see the `project-profile` skill):

   ```markdown
   ## Task tracker
   tracker: github          # github | gitlab | jira | linear | clickup | none
   tracker_project: acme/web  # optional: GitHub owner/repo, GitLab group/project, Jira project key, Linear team key, ClickUp list ID
   ```

2. **Auto-detect** from what is available, in this order:
   - Ticket reference shape in the user input:

     | Input | Tracker |
     |---|---|
     | `https://github.com/<owner>/<repo>/issues/<n>`, `#123`, `owner/repo#123` | GitHub |
     | `https://gitlab.com/<group>/<project>/-/issues/<n>` (or a self-hosted GitLab host), `group/project#123` | GitLab |
     | `https://<site>.atlassian.net/browse/ABC-123` | Jira |
     | `https://linear.app/<team>/issue/ABC-123/...` | Linear |
     | `https://app.clickup.com/t/<id>`, `CU-<id>`, a bare 7-9 character alphanumeric ID | ClickUp |
     | Bare `ABC-123` | Jira or Linear: pick the one with connected tools; if both or neither, ask once |
     | `#123` with a GitLab `origin` remote | GitLab |

   - Connected MCP tools: `mcp__github__*`, `mcp__gitlab__*`, `mcp__atlassian__*`/`mcp__jira__*`, `mcp__linear__*`, `mcp__clickup__*`.
   - Authenticated CLIs: `gh auth status` (GitHub), `glab auth status` (GitLab).
   - The `origin` remote host: `github.com` suggests GitHub Issues, a GitLab host suggests GitLab Issues.

3. **Fallback: `none`.** Work from the pasted description. When a ticket must be created, write it to `.shipframe/tasks/<slug>.md` (or print it for the user to paste) and continue. Never block a workflow or repeatedly ask the user to connect a tracker; mention once that a tracker can be configured with `tracker:` in the project profile.

If a tracker is selected but its tools are missing or fail, say so once, fall back to `none`, and keep going.

## Per-tracker operations

| Tracker | Read a ticket | Create a ticket | Link it from a PR/MR |
|---|---|---|---|
| GitHub | `gh issue view <n> --json title,body,labels,comments` or `mcp__github__issue_read` | `gh issue create --title "<t>" --body-file <file>` or `mcp__github__issue_write` (`method: create`) | `Closes #<n>` in the PR body (`owner/repo#<n>` across repos) |
| GitLab | `glab issue view <n> --comments` or GitLab MCP | `glab issue create --title "<t>" --description "<body>"` | `Closes #<n>` in the MR description |
| Jira | Jira/Atlassian MCP (`getJiraIssue`-style tool) | Jira/Atlassian MCP (`createJiraIssue`-style tool) | Put the key (`ABC-123`) in the branch name, commit, or PR title (smart links); add the browse URL |
| Linear | Linear MCP (`get_issue`-style tool) | Linear MCP (`create_issue`-style tool) | Put the key (`ABC-123`) in the branch name or PR title; `Fixes ABC-123` in the body closes it on merge |
| ClickUp | `mcp__clickup__clickup_get_task` | `mcp__clickup__clickup_get_workspace_hierarchy` then `mcp__clickup__clickup_create_task` | `https://app.clickup.com/t/<id>` in the PR body; `CU-<id>` in the branch name if the ClickUp GitHub integration is enabled |
| none | Use the pasted text | `.shipframe/tasks/<slug>.md` | Paste the task summary into the PR body |

MCP tool names vary by server; use whichever matching tools the session exposes. ClickUp is not registered in ShipFrame's `.mcp.json` by default; teams that use it add the ClickUp MCP server themselves.

## Ticket bodies

The templates in `templates/tasks/` (`[US]`, `[BUG]`, `[IMP]`, `[TASK]`, `[SPIKE]`) are plain Markdown. The first heading is the ticket title; everything below it is the body, which renders as a GitHub or GitLab issue, a Jira or Linear description, or a ClickUp description. Subtasks map to GitHub/GitLab task-list issues or sub-issues, Jira sub-tasks, Linear sub-issues, ClickUp subtasks, or sections of the local task file.
