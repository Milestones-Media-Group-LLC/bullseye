# Bullseye

The Flutter Unslop skill lives in [skills/flutter-unslop](skills/flutter-unslop). It is adapted from unslop by Damir Sokolovsky (@heydamir), CC BY 4.0. A small theme demo is in [demo](demo).

Hit the screen you meant.

Bullseye is a Melos 8 workspace on Dart 3.9. Each domain is a package in the pub workspace. The binary only assembles them. A build_runner hook reads `lib/bullseye_plugins.yaml` and generates the registry the executable imports.

| Package | What it owns |
|---|---|
| `bullseye_core` | The Dart graph, the brief, analyzer and test logs. No Flutter. |
| `bullseye_flutter` | Framework rules. Not a design kit. |
| `bullseye_material` | Material misses. Runs only on files that import Material. |
| `bullseye_cupertino` | Cupertino misses, including mixing the two kits. |
| `bullseye_riverpod` | Riverpod patterns and anti-patterns. See `patterns.md`. |
| `bullseye_getx` | GetX. |
| `bullseye_bloc` | BLoC and Cubit. |
| `bullseye_provider` | Provider and `ChangeNotifier`. |
| `bullseye_melos` | Which members are Flutter and which must not import it. |
| `bullseye_builder` | The build_runner hook. |
| `bullseye` | The CLI binary. |
| `bullseye_mcp` | The MCP server. |

```
dart pub get
dart run melos bootstrap
dart run melos run test
dart run melos run build
```

`build` runs `build_runner` in the binary package, then compiles `build/bullseye` and `build/bullseye-mcp`. Adding a domain is a pubspec dependency plus one line in [packages/bullseye/lib/bullseye_plugins.yaml](packages/bullseye/lib/bullseye_plugins.yaml).

## Analysis guarantees and local policy

The parser uses Dart analyzer syntax trees; it does not resolve symbols against
the target project's SDK or dependencies. Name-only graph edges and pattern
findings are explicitly heuristic. Queries rebuild the graph from current
sources; the MCP process reuses unchanged parsed files. It never trusts a
previous graph.json as authoritative.

Run `bullseye findings .` or call `bullseye_findings` for versioned JSON
containing rule ID, file, line, remediation, severity and confidence. Pattern
matches also include a column reference. Configure workspace-specific
exceptions in `bullseye.json`:

```json
{
  "disabledRules": ["state.future_builder"],
  "severity": {"state.double_owner": "error"}
}
```

Default severity is warning. All existing rule IDs are unchanged. Policies
override reporting, not code execution. State ownership guidance remains
advisory.

MCP runs locally with the current directory as its authorized root by default.
Pass one or more `--root /absolute/workspace` arguments to explicitly scope
access. Tool arguments cannot grant access to new roots. Paths are canonicalized,
directory links are not traversed, and symlinked output paths are rejected.
This is a local trust boundary, not an OS sandbox; use OS-level isolation for
untrusted or concurrently modified workspaces.

CI bootstraps the workspace, regenerates the registry, analyzes, tests and
compiles both executables.
