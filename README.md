<p align="center">
  <img alt="Bullseye — See the codebase. Hit the target. Map. Inspect. Verify." src="docs/brand/assets/hero-dark.svg" width="100%">
</p>

# Bullseye

**See the codebase. Hit the target.**

Local, framework-aware architectural intelligence for the Dart™ and Flutter™ ecosystems.

**Give every agent a clear target.**

A dart needs a target. An agent needs context. Bullseye gives developers and AI coding agents a compact map of a workspace, its state ownership, and its architectural findings. Navigate directly to relevant code, evaluate workspace findings against project policy, and surface file-level warnings directly in the Dart analyzer and IDE.

[Get started](#get-started) · [MCP integration](#connect-an-ai-agent) · [Analyzer plugin](#analyzer-plugin) · [Architecture](#architecture) · [Flutter Unslop](#flutter-unslop)

[![Dart CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)

## Map. Inspect. Verify.

Map the field. Aim at the relevant code. Verify the impact.

| Map | Inspect | Verify |
| --- | --- | --- |
| Build a code graph and concise project brief. | Query types, relationships, state ownership, and policy findings. | Condense analyzer and test output into actionable diagnostics. |

- **Context with a purpose.** Start with the map and inspect the source relevant to your task rather than blindly reading an entire workspace.
- **Framework-aware analysis.** Dedicated domains cover Flutter, Material, Cupertino, Riverpod, GetX, BLoC, Provider, and Melos.
- **Evidence over guesses.** Findings include stable rule IDs, locations, remediation, severity, and confidence; name-only graph relationships remain explicitly heuristic.
- **Local by design.** The CLI and MCP server analyze source on your machine without requiring a model provider or API key. Your MCP client may transmit returned context according to its own configuration.
- **Policy belongs to the project.** Enable or disable reporting for rules and override severities through workspace configuration.

Bullseye complements the Dart analyzer and test runner. It does not replace them, guarantee architectural correctness, or require an LLM.

<sub>Dart and the related logo are trademarks of Google LLC. We are not endorsed by or affiliated with Google LLC. Flutter and the related logo are trademarks of Google LLC. Bullseye is an independent project. See the [Dart brand guidelines](https://dart.dev/brand) and [Flutter brand guidelines](https://docs.flutter.dev/brand).</sub>

## Choose your integration

| Surface | Best for |
| --- | --- |
| [CLI](packages/bullseye) | Local workspace maps, type queries, structured findings and diagnostic summaries. |
| [Bullseye MCP](packages/bullseye_mcp) | Targeted workspace context for AI agents. |
| [Dart analyzer plugin](packages/bullseye_plugin) | File-level architecture, state, logic and UX warnings in `dart analyze`, supported IDEs and the Dart MCP analyzer. |

Use the official Dart and Flutter MCP server alongside Bullseye for language tooling, diagnostics and tests. All three Bullseye surfaces reuse the same domain rules where applicable; workspace-level checks remain in the CLI/MCP graph workflow.

## Get started

Requires Dart 3.13 or newer and a compatible Melos 8 environment. Clone this repository, then run the following from its root:

```sh
dart pub get
dart run melos bootstrap
dart run melos run build
```

The build produces `build/bullseye` and `build/bullseye-mcp` (platform-specific executable extensions may apply).

From the Bullseye checkout, point the CLI at your application:

```sh
./build/bullseye map /path/to/app
./build/bullseye brief /path/to/app
./build/bullseye query RouteBoardReady /path/to/app
./build/bullseye findings /path/to/app
```

The map writes three inspectable artifacts inside the target workspace:

| Artifact | Purpose |
| --- | --- |
| `.bullseye/brief.md` | Compact project overview, state-owner guidance, graph hubs, and suggested source locations. |
| `.bullseye/scan.md` | Human-readable rule findings and remediation. |
| `.bullseye/graph.json` | Machine-readable graph and versioned findings. |

The `brief`, `query`, and `findings` commands analyze current inputs rather than depending on a previously written graph. To compress diagnostic logs, run the analyzer or test runner in your application directory and pipe its output to the Bullseye executable:

```sh
dart analyze --format=machine 2>&1 | /path/to/bullseye/build/bullseye analyze -
dart test --reporter json | /path/to/bullseye/build/bullseye test -
```

These commands summarize output; use the original analyzer and test exit statuses when enforcing CI gates.

## Connect an AI agent

Register two servers. They are not substitutes.

| Server | Command | Use it for |
| --- | --- | --- |
| Dart and Flutter MCP | `dart mcp-server` | The language: `analyze_files`, fixes, format, symbols, pub, pub.dev, tests, and a running app. |
| Bullseye | `build/bullseye-mcp` | The screen: the brief, the graph, and which state owner the project already uses. |

```json
{
  "mcpServers": {
    "dart": {
      "command": "dart",
      "args": ["mcp-server"]
    },
    "bullseye": {
      "command": "/absolute/path/to/bullseye/build/bullseye-mcp",
      "args": ["--root", "/absolute/path/to/app"]
    }
  }
}
```

The exact configuration location depends on your client. The Bullseye server supports multiple `--root` arguments; if omitted, the launch directory is the authorized root.

| MCP tool | Purpose |
| --- | --- |
| `bullseye_map` | Map a project and return its concise brief. |
| `bullseye_query` | Inspect a type and related graph edges. |
| `bullseye_findings` | Return the versioned graph and structured findings. |
| `bullseye_analyze` | Collapse a machine log you already have. Skip this when `analyze_files` already returned a short result. |
| `bullseye_test` | Collapse a JSON test log you already have. Skip this when the Dart server already returned the failures. |

Start with the map, query relevant types, inspect the actual source where necessary, then use the Dart server to analyze, fix, and test. Do not ask the Dart server which state package owns a screen, and do not ask Bullseye to format, resolve a symbol, or drive a running app.

See [MCP documentation](packages/bullseye_mcp/README.md) for the request parameters and trust boundary.

### Analyzer plugin

`bullseye_plugin` integrates file-level Bullseye rules into the Dart analysis server. Although the Dart plugin API was introduced earlier, this checkout requires Dart 3.13 or newer. Build the Bullseye workspace first to generate the shared domain registry, then add the following to the application's `analysis_options.yaml`:

```yaml
plugins:
  bullseye_plugin:
    path: /absolute/path/to/bullseye/packages/bullseye_plugin
```

Restart the analysis server. A warning is reported as `bullseye/<rule>`, with dots in the rule id turned into underscores (`state.flag_soup` becomes `bullseye/state_flag_soup`). Once those warnings are in the Dart server's result, do not ask Bullseye to find them again.

Workspace checks need every member pubspec. `melos.flutter_import_in_dart_package` stays on `bullseye_map`. It is not an analyzer diagnostic. The current plugin emits warnings and does not apply the workspace's `bullseye.json` severity or disabled-rule configuration; that policy applies to the workspace scan. See the [analyzer plugin guide](packages/bullseye_plugin/README.md) for setup and limits.


## State and architecture

Bullseye is informed by **State Driven Design**: make state explicit, identify the source of truth, model mutually exclusive states deliberately, and keep rendering separate from state ownership.

The state-management domains help identify common patterns and anti-patterns across the project's existing stack. They are not proof that transitions are valid or that an application has a single correct architecture.

Customize rule reporting with `bullseye.json` in the target workspace:

```json
{
  "disabledRules": ["state.future_builder"],
  "severity": {
    "state.double_owner": "error"
  }
}
```

For CLI/MCP workspace findings, supported severity values are `info`, `warning`, and `error`. Rules default to warning unless otherwise specified. Severity is reporting metadata, not an automatic failure gate. Analyzer plugin diagnostics are currently warnings independent of this workspace policy.

## Architecture

Bullseye is a Dart pub workspace orchestrated by Melos 8. Its domain plugins contribute analysis independently; the CLI assembles them using a generated registry.

| Package | Responsibility |
| --- | --- |
| [`bullseye_core`](packages/bullseye_core) | Dart AST parsing, project graph, policies, briefs, and diagnostic summaries. No Flutter dependency. |
| [`bullseye_flutter`](packages/bullseye_flutter) | Flutter framework rules. |
| [`bullseye_material`](packages/bullseye_material) | Material-specific rules. |
| [`bullseye_cupertino`](packages/bullseye_cupertino) | Cupertino-specific rules and design-kit mixing. |
| [`bullseye_riverpod`](packages/bullseye_riverpod) | Riverpod patterns and anti-patterns. |
| [`bullseye_getx`](packages/bullseye_getx) | GetX analysis. |
| [`bullseye_bloc`](packages/bullseye_bloc) | BLoC and Cubit analysis. |
| [`bullseye_provider`](packages/bullseye_provider) | Provider and ChangeNotifier analysis. |
| [`bullseye_melos`](packages/bullseye_melos) | Flutter/Dart workspace boundaries. |
| [`bullseye_plugin`](packages/bullseye_plugin) | Analysis server plugin. The same file-level rules, inside `dart analyze`. |
| [`bullseye_builder`](packages/bullseye_builder) | Plugin registry generation. |
| [`bullseye`](packages/bullseye) | CLI and assembled domain registry. |
| [`bullseye_mcp`](packages/bullseye_mcp) | MCP transport and workspace access. |

To add a domain, add its pubspec dependency and registration entry in [bullseye_plugins.yaml](packages/bullseye/lib/bullseye_plugins.yaml), then regenerate the registry with the build command.

## Analysis guarantees and limits

- The parser uses Dart analyzer syntax trees, but does **not** currently resolve symbols against the target SDK or dependencies. Cross-file name matches and pattern-based findings are heuristic.
- Queries use current inputs. The MCP process reuses exact-match parsed source; graph projections and findings are rebuilt rather than incrementally persisted.
- The local server canonicalizes paths, does not traverse directory links, and rejects symlinked output paths. Tool arguments cannot grant additional workspace access. This is not an OS sandbox; isolate untrusted or concurrently modified workspaces at the OS level.
- Findings are evidence for review, not a guarantee that code is correct or secure. No claim of measured token savings or review accuracy is made.

## Flutter Unslop

*Hit the screen you meant.*

The [Flutter Unslop skill](skills/flutter-unslop) applies Bullseye to state, logic, layout, and visual quality. A small [theme demo](demo) illustrates the design direction. The [route board](examples) is that screen twice: [before](examples/before) is what agents emit, [after](examples/after) is the sealed union on one Riverpod owner. Both enable the analyzer plugin. Dart CI maps them. Flutter is only required to run them.

The skill is adapted from [unslop](https://github.com/heydamir/unslop) by Damir Sokolovsky (@heydamir), CC BY 4.0. See [NOTICE.md](NOTICE.md) for attribution and changes. This attribution applies to the adapted skill; it does not declare a repository-wide license.

## Development

```sh
dart pub get
dart run melos bootstrap
dart run melos run build
dart run melos run analyze
dart run melos run test
```

[GitHub Actions](https://github.com/Milestones-Media-Group-LLC/bullseye/actions/workflows/ci.yml) verifies bootstrap, build, analysis, and tests.

See the [brand guide](docs/brand.md) and [logo and wordmark creative brief](docs/brand/logo-creative-brief.md) for product positioning and identity. The [visual assets](docs/brand/assets) include editable light and dark marks, wordmarks, hero graphics, and avatar artwork.

---

Bullseye · Milestones Media Group
