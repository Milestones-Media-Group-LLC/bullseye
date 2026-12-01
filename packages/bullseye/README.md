<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../docs/brand/assets/wordmark-dark.svg">
  <img src="../../docs/brand/assets/wordmark-light.svg" alt="Bullseye" width="300">
</picture>

# Bullseye CLI

**See the codebase. Hit the target.**

Map the field. Aim at the relevant code. Verify the impact.

The local command-line interface for Bullseye: framework-aware code maps, architectural findings, and concise diagnostics for Dart and Flutter workspaces.

Build the executable from the [repository root](../../README.md#get-started), then run the following against your application:

```sh
bullseye map /path/to/app
bullseye brief /path/to/app
bullseye query RouteBoardReady /path/to/app
bullseye findings /path/to/app
```

Use the absolute executable path if it is not on your PATH.

| Command | Result |
| --- | --- |
| `map [dir]` | Writes the brief, scan, and graph into `.bullseye/`. |
| `brief [dir]` | Prints a fresh brief. |
| `query <type> [dir]` | Shows current matching types and graph relationships. |
| `findings [dir]` | Prints versioned JSON graph and findings. |
| `analyze [file]` | Summarizes machine-format analyzer output. |
| `test [file]` | Summarizes JSON-reporter test output. |

Pass `-` or omit the file to read diagnostic logs from stdin.

```sh
dart analyze --format=machine 2>&1 | bullseye analyze -
dart test --reporter json | bullseye test -
```

These summarizers do not replace the original analyzer/test exit statuses.

Start with the brief, inspect relevant types, then review source and verify changes. The [fixtures](fixtures) illustrate state, logic, and UX patterns the domain rules detect.

See [analysis limits](../../README.md#analysis-guarantees-and-limits) and [workspace policy](../../README.md#state-and-architecture).
