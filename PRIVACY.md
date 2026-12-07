# ShipFrame Privacy Policy

**Last updated:** 2026-12-07

ShipFrame is an open-source (MIT) set of AI coding workflows: skills, agents, prompts, an installer, a command-line tool and a read-only MCP server. This policy covers those components, the ChatGPT/Codex and Claude plugins built from them, and the website https://shipframe.hackeruna.com/.

## What ShipFrame collects

**Nothing.** ShipFrame has no accounts, no telemetry and no servers of its own. The skills and agents are instructions that run inside the AI tool you already use (ChatGPT, Codex, Claude, Cursor and others). Your prompts, code and files are handled by that tool under its own privacy policy; ShipFrame does not receive them.

## Network requests ShipFrame makes

- `shipframe doctor` checks the public npm registry (`registry.npmjs.org`) for a newer version. The request sends no identifiers, times out after 3 seconds and can be turned off with `SHIPFRAME_NO_UPDATE_CHECK=1`.
- Installing or upgrading downloads ShipFrame from npm, GitHub or Homebrew, which apply their own policies.
- `shipframe star` stars the GitHub repository only when you run it, through your own `gh` login.
- The optional pull-request reviewer sends the diff to the AI provider **you** configure, with **your** API key, from **your** CI. ShipFrame never sees it.
- The MCP server (`shipframe mcp`) makes no network requests.

## Website

https://shipframe.hackeruna.com/ uses Google Analytics 4 to count visits and clicks in aggregate (pages viewed, approximate country, device type, referrer). It does not ask for or store your name, email or account details. Google processes that data under its own privacy policy: https://policies.google.com/privacy. You can block it with any analytics or content blocker without losing any functionality.

## Children

ShipFrame is a developer tool and is not directed to children.

## Changes

Changes to this policy are published in this file; its Git history shows every revision: https://github.com/juanitourquiza/shipframe/commits/main/PRIVACY.md

## Contact

Open an issue at https://github.com/juanitourquiza/shipframe/issues, or report a security problem privately as described in [SECURITY.md](SECURITY.md).
