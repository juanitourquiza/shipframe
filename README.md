# ShipFrame (Claude plugin directory build)

AI coding workflows for teams that plan, prove, and ship: 44 skills and
11 agents that plan before coding, write the failing test first, review
diffs for quality and security, and refuse to call a release done without
evidence.

This branch is generated from https://github.com/juanitourquiza/shipframe by
`scripts/build-claude-directory-plugin.py` on every release. It leaves out the
prompt-routing hooks, the local Playwright MCP server, bundled scripts and
pre-approved tools beyond Read/Grep/Glob/LS, which the Claude directory accepts
only from verified organizations. For the full plugin:

```
/plugin marketplace add juanitourquiza/shipframe
/plugin install shipframe@shipframe
```

Do not edit this branch by hand; changes go to `main`.
