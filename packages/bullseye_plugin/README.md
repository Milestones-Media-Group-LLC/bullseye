<p align="center">
  <img src="../../docs/brand/assets/wordmark-readme.svg" alt="Bullseye" width="300">
</p>

# Bullseye analyzer plugin

**See the codebase. Hit the target.**

Bring Bullseye's file-level state, logic, architecture and UX findings into Dart's analysis server. Use the same domain rules in `dart analyze`, supported IDEs and the official Dart MCP server's `analyze_files` tool.

## Setup

This checkout requires Dart 3.14 or newer. The plugin is a local workspace package (`publish_to: none`), not a published pub.dev dependency.

1. Build Bullseye from the [repository root](../../README.md#get-started) to generate the shared domain registry.
2. Add the plugin to the target application's `analysis_options.yaml` (merge into an existing `plugins` map if needed).

```yaml
plugins:
  bullseye_plugin:
    path: /absolute/path/to/bullseye/packages/bullseye_plugin
```

3. Restart the IDE's analysis server or run `dart analyze` in the target project.

## Diagnostics

The plugin emits warnings with snake_case diagnostic codes, e.g. `state_flag_soup` for the domain rule `state.flag_soup`. Messages start with `Bullseye <rule id>` and include remediation guidance. The plugin does not register automatic fixes.

To accept a finding, use the analyzer's ignore comments with the plugin's package name as the prefix. `bullseye/<code>` does not work:

```dart
// ignore: bullseye_plugin/logic_fake_delay
await Future<void>.delayed(latency);
```

`// ignore_for_file: bullseye_plugin/<code>` covers a whole file. `bullseye map`, `bullseye findings` and the MCP tools honor the same comments, so every surface reports the same hits.

File-level rules are shared with the CLI/MCP domain scanner, including language, Flutter, Material, Cupertino and supported state-management patterns. Files ending in `.g.dart` and paths containing `.dart_tool` are skipped.

## Scope and limitations

- This is a file-level rule adapter; it reparses the current unit using Bullseye's parser. It does not make Bullseye's graph fully symbol-resolved.
- Workspace-wide rules such as `melos.flutter_import_in_dart_package` require workspace context and remain available via `bullseye map` or `bullseye_map`.
- The current adapter reports warnings and applies the shared file filter (`.gitignore`, `.bullseyeignore`, `exclude`) and `bullseye.yaml`/`bullseye.json` rule policy. CLI/MCP workspace scans apply those overrides separately.
- Warnings are evidence for review, not proof of an architectural defect.

For AI-assisted development, register both the official Dart MCP and [Bullseye MCP](../bullseye_mcp). Use Dart MCP for analyzer diagnostics, fixes and tests; use Bullseye for workspace maps, state ownership guidance and graph queries. Avoid rediscovering the same file-level warnings when the Dart analyzer has already surfaced them.
