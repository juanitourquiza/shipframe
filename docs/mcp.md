# ShipFrame MCP server

`shipframe mcp` runs ShipFrame as a [Model Context Protocol](https://modelcontextprotocol.io/) server over stdio. Any MCP client gets the ShipFrame workflows without installing skills into the agent: Claude Desktop, Claude Code, Cursor, VS Code / Copilot, Windsurf, Codex, Gemini CLI, Zed and others.

The server is read-only. It never writes files, runs commands or reaches the network; it serves the skills bundled in the npm package and classifies prompts locally. It has no dependencies beyond Node.js 18+.

## What it exposes

| Kind | Name | What it does |
|---|---|---|
| Tool | `route` | Classifies a request and returns the intent, the ordered workflow (for example `project-memory-refresh → bug-diagnosis → tdd → implement-task → code-review → create-pr`) and the skills to load. |
| Tool | `list_skills` | Every skill with its one-line description. |
| Tool | `get_skill` | The full `SKILL.md` for one skill. |
| Prompts | one per skill | Pick `code-review`, `tdd`, `plan-expert`… from the client's prompt menu; the optional `task` argument says what to apply it to. |
| Resources | `shipframe://skills/<name>`, `shipframe://routing` | The skills and the routing table, for clients that attach resources. |

The server also sends instructions at startup telling the model to call `route` before substantive work and to load the skills it names. Clients that only support tools (most of them) get the whole workflow through `route` and `get_skill`.

## Where it is listed

- Official MCP Registry: `io.github.juanitourquiza/shipframe` (https://registry.modelcontextprotocol.io), published on every stable release.
- npm: `shipframe` (the `mcp` subcommand).

## Set it up

Every client runs the same command: `npx -y shipframe@latest mcp`.

### Claude Code

```bash
claude mcp add shipframe -- npx -y shipframe@latest mcp
```

Claude Code users usually want the plugin instead (`/plugin install shipframe --marketplace juanitourquiza/shipframe`): it adds agents and the prompt hook on top of the skills. The MCP server suits clients without plugins.

### Claude Desktop

Settings → Developer → Edit Config, then add to `claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "shipframe": { "command": "npx", "args": ["-y", "shipframe@latest", "mcp"] }
  }
}
```

### Cursor

`~/.cursor/mcp.json` (all projects) or `.cursor/mcp.json` (one project):

```json
{
  "mcpServers": {
    "shipframe": { "command": "npx", "args": ["-y", "shipframe@latest", "mcp"] }
  }
}
```

### VS Code (GitHub Copilot agent mode)

`.vscode/mcp.json`:

```json
{
  "servers": {
    "shipframe": { "type": "stdio", "command": "npx", "args": ["-y", "shipframe@latest", "mcp"] }
  }
}
```

### Codex CLI

```bash
codex mcp add shipframe -- npx -y shipframe@latest mcp
```

### Gemini CLI, Windsurf, Zed and others

Use the client's stdio server setting with command `npx` and arguments `-y shipframe@latest mcp`.

## Try it

Ask the agent: *"Use ShipFrame to fix the login bug that returns 500."* It should call `route`, get the `bug` workflow, load `bug-diagnosis` with `get_skill`, and reproduce the bug with a failing test before patching.

## Updates

`shipframe@latest` resolves the newest release each time the client starts the server. Pin a version (`shipframe@1.6.0`) for reproducible setups.
