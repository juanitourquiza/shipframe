# Claude Plugin Directory Submission Packet — ShipFrame v1.6.0

**Status:** Ready for submission (prepared 2026-12-07). Not evidence of submission or acceptance. The earlier v0.4.1 packet was never submitted.
**Owner:** Juan Urquiza  
**Prepared on:** 2026-12-07  
**Scope:** Manual submission packet for the Claude Code community plugin directory.

Avoid any public wording that presents ShipFrame as official, accepted, approved, or Anthropic verified. Update the status to **Submitted / pending review** only after the form submission is complete.

## Product details

| Field | Value |
| --- | --- |
| Name | ShipFrame |
| Public repo | https://github.com/juanitourquiza/shipframe |
| GitHub release | v1.6.0 — https://github.com/juanitourquiza/shipframe/releases/tag/v1.6.0 |
| Landing page | https://shipframe.hackeruna.com/ |
| Works with | Claude Code |
| License | MIT |
| Ships | 44 skills, 14 agents, an advisory prompt fast-path hook, an orchestrator guard hook, and the optional Playwright test MCP server (no ClickUp or other account-bound MCP by default) |

## Paste-ready submission copy

### Name

```text
ShipFrame
```

### Short description

```text
AI coding workflows for teams that plan, prove, and ship.
```

### Long description

```text
ShipFrame gives Claude Code 44 reusable skills and 14 agents for disciplined software delivery: it plans before coding, writes the failing test first, reviews diffs for quality and security, files tasks in GitHub, GitLab, Jira, Linear, ClickUp or Markdown, keeps a Markdown project wiki in Git, and refuses to call a release done without deploy evidence.
```

### Works with

```text
Claude Code
```

### Tags

```text
ai-coding, workflow, skills, agents, planning, tdd, code-review, security, release, evidence
```

### Repository URL

```text
https://github.com/juanitourquiza/shipframe
```

### Release URL

```text
https://github.com/juanitourquiza/shipframe/releases/tag/v1.6.0
```

### Landing URL

```text
https://shipframe.hackeruna.com/
```

## Install commands to include when useful

ShipFrame can currently be tested as a GitHub-backed marketplace:

```text
/plugin marketplace add juanitourquiza/shipframe
/plugin install shipframe@shipframe
```

After install, reload plugins if Claude Code prompts for it:

```text
/reload-plugins
```

## Submission checklist

- [x] Public repository and v1.6.0 GitHub release are available.
- [x] `claude plugin validate .` passes (one expected warning: the root `CLAUDE.md` is contributor context, not plugin context).
- [x] No public copy claims "official" or "Anthropic verified".
- [ ] Form submitted by Juan.
- [ ] Status in this file updated to "Submitted / pending review".

## Validation evidence

Verified from the ShipFrame repository root on 2026-12-07:

| Check | Result |
| --- | --- |
| `claude plugin validate .` | Passed with 1 expected warning (root `CLAUDE.md`) |
| Latest GitHub release | `v1.6.0` |

## Manual submission notes

According to the current Claude Code plugin documentation:

- Community marketplace submissions go through in-app forms on claude.ai or Console.
- The claude.ai form may require a Team or Enterprise organization with directory-management access.
- Individual authors can use the Console form.
- The review pipeline runs `claude plugin validate ./your-plugin` plus automated safety screening.
- Approved community plugins are pinned to a commit SHA in the `anthropics/claude-plugins-community` catalog; public catalog sync may be delayed.
- The submission form does **not** add a plugin to the official Anthropic marketplace.

Use the Console form if the claude.ai admin form is unavailable for the account:

```text
https://platform.claude.com/plugins/submit
```

## Validation commands

Run these from the ShipFrame repository root before submitting:

```bash
claude plugin validate .
bash -n install.sh
shellcheck install.sh
./install.sh --doctor --repo-only
```

Optional full installer regression gate:

```bash
./tests/test-install.sh
```

## Link verification commands

```bash
curl -I -L https://github.com/juanitourquiza/shipframe
curl -I -L https://github.com/juanitourquiza/shipframe/releases/tag/v1.6.0
curl -I -L https://shipframe.hackeruna.com/
```


## Source links

- Claude Code plugin creation and submission docs: https://code.claude.com/docs/en/plugins
- Claude Code marketplace discovery docs: https://code.claude.com/docs/en/discover-plugins
- Claude Code marketplace validation docs: https://code.claude.com/docs/en/plugin-marketplaces
- Claude plugins directory: https://claude.com/plugins
