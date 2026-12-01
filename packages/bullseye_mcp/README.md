<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../docs/brand/assets/wordmark-dark.svg">
  <img src="../../docs/brand/assets/wordmark-light.svg" alt="Bullseye" width="300">
</picture>

# Bullseye MCP

**Give every agent a clear target.**

Targeted code context for AI agents.

Bullseye exposes local Dart and Flutter project analysis to compatible Model Context Protocol clients through a stdio server. It does not call an LLM or require a model API key.

## Configure

Build from the [repository root](../../README.md#get-started). Configure your MCP client using absolute executable and workspace paths:

```json
{
  "mcpServers": {
    "bullseye": {
      "command": "/absolute/path/to/bullseye/build/bullseye-mcp",
      "args": ["--root", "/absolute/path/to/app"]
    }
  }
}
```

Repeat `--root` for each explicitly authorized workspace. Without arguments, the server authorizes its launch directory.

## Tools

| Tool | Arguments | Result |
| --- | --- | --- |
| `bullseye_map` | `root` | Project brief and written `.bullseye/` artifacts. |
| `bullseye_query` | `root`, `name` | Matching type names and graph edges. |
| `bullseye_findings` | `root` | Versioned JSON graph and findings, including severity and confidence. |
| `bullseye_analyze` | Exactly one of `log` or `path` | Machine-format analyzer log summary. |
| `bullseye_test` | Exactly one of `log` or `path` | JSON-reporter test log summary. |

### Agent workflow

1. Map the target workspace.
2. Query the relevant type and inspect its relationships.
3. Read the necessary source and review findings in context.
4. Make the change only with the appropriate user authority.
5. Run the analyzer and tests; pass their logs to Bullseye if a concise summary helps.

## Local trust boundary

Tool arguments cannot extend launcher-authorized roots. File and directory paths are canonicalized. Directory links are not traversed by the workspace scanner, and symlinked analysis outputs are rejected. This is a local authorization layer, not an OS sandbox.

The server itself performs local analysis. The MCP client may send returned content to a model or other service according to its configuration. Do not assume that using a local MCP server guarantees end-to-end privacy.

Queries rebuild the graph using current sources and may reuse unchanged parse results. The graph is syntax-aware rather than fully symbol-resolved; pattern and name-based findings remain heuristic.

See [analysis guarantees and limits](../../README.md#analysis-guarantees-and-limits).
