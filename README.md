<p align="center">
  <img alt="Bullseye — See the codebase. Hit the target. Map. Inspect. Verify." src="docs/brand/assets/hero-dark.svg" width="100%">
</p>

# Bullseye

**See the codebase. Hit the target.**

Local, framework-aware architectural intelligence for the Dart™ and Flutter™ ecosystems.

**Give every agent a clear target.**

A dart needs a target. An agent needs context. Bullseye gives developers and AI coding agents a compact map of a workspace, its state ownership, and its architectural findings. Navigate directly to relevant code, evaluate workspace findings against project policy, and surface file-level warnings directly in the Dart analyzer and IDE.

[Get started](#get-started) · [MCP integration](#connect-an-ai-agent) · [Analyzer plugin](#analyzer-plugin) · [Architecture](#architecture) · [Flutter Unslop](#flutter-unslop)

[![Dart CI](https://github.com/Milestones-Media-Group-LLC/bullseye/actions/workflows/ci.yml/badge.svg)](https://github.com/Milestones-Media-Group-LLC/bullseye/actions/workflows/ci.yml)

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
| [CLI](packages/bullseye_cli) | Local workspace maps, type queries, structured findings and diagnostic summaries. |
| [Bullseye MCP](packages/bullseye_mcp) | Targeted workspace context for AI agents. |
| [Dart analyzer plugin](packages/bullseye_plugin) | File-level architecture, state, logic and UX warnings in `dart analyze`, supported IDEs and the Dart MCP analyzer. |

Use the official Dart and Flutter MCP server alongside Bullseye for language tooling, diagnostics and tests. All three Bullseye surfaces reuse the same domain rules where applicable; workspace-level checks remain in the CLI/MCP graph workflow.

## Get started

Requires Dart 3.14 or newer and a compatible Melos 8 environment. Clone this repository, then run the following from its root:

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
./build/bullseye findings --fail-on=warning /path/to/app
./build/bullseye findings --fail-on=warning --baseline=.bullseye-baseline.json /path/to/app
./build/bullseye findings --update-baseline=.bullseye-baseline.json /path/to/app
```

### CI severity gate and baselines

Without `--fail-on`, `bullseye findings` prints versioned JSON and exits `0` for backward compatibility. In CI, pass `--fail-on=<info|warning|error>` to fail on findings at or above that severity, and optionally `--baseline=<path>` to ratchet existing `(file, rule)` counts while failing on any new hit or count increase:

```sh
# Enforce zero warnings
./build/bullseye findings --fail-on=warning .

# Enforce baseline ratchet (fail only on new hits or count increases)
./build/bullseye findings --fail-on=warning --baseline=.bullseye-baseline.json .

# Refresh committed baseline after burning down warnings
./build/bullseye findings --update-baseline=.bullseye-baseline.json .
```

| Exit code | Meaning |
| --- | --- |
| `0` | Success (no unbaselined findings at or above `--fail-on`, or `--fail-on` omitted). |
| `1` | Policy violation (one or more unbaselined findings meet or exceed `--fail-on`; details printed to stderr while stdout stays valid JSON). |
| `2` | Invalid configuration (`bullseye.json`/`bullseye.yaml`), invalid baseline JSON, or I/O error. |
| `64` | CLI usage error (unknown option, invalid severity, or missing value). |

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

`bullseye_plugin` integrates file-level Bullseye rules into the Dart analysis server. Although the Dart plugin API was introduced earlier, this checkout requires Dart 3.14 or newer. Build the Bullseye workspace first to generate the shared domain registry, then add the following to the application's `analysis_options.yaml`:

```yaml
plugins:
  bullseye_plugin:
    path: /absolute/path/to/bullseye/packages/bullseye_plugin
```

Restart the analysis server. A warning's code is the rule id with dots turned into underscores (`state.flag_soup` becomes `state_flag_soup`). Silence an accepted finding with `// ignore: bullseye_plugin/state_flag_soup`; the CLI and MCP honor the same comment. Once those warnings are in the Dart server's result, do not ask Bullseye to find them again.

Workspace checks need every member pubspec. `melos.flutter_import_in_dart_package` stays on `bullseye_map`. It is not an analyzer diagnostic. The current plugin emits warnings and does not apply the workspace's `bullseye.json` severity or disabled-rule configuration; that policy applies to the workspace scan. See the [analyzer plugin guide](packages/bullseye_plugin/README.md) for setup and limits.


## State and architecture

Bullseye is informed by **State Driven Design**: make state explicit, identify the source of truth, model mutually exclusive states deliberately, and keep rendering separate from state ownership.

The state-management domains help identify common patterns and anti-patterns across the project's existing stack. They are not proof that transitions are valid or that an application has a single correct architecture.

Customize rule reporting and file selection with `bullseye.yaml` in the target workspace:

```yaml
disabledRules:
  - state.future_builder
severity:
  state.double_owner: error
exclude:            # gitignore-style patterns, root config only
  - "**/legacy_*.dart"
  - "!lib/legacy_keep.dart"
useGitignore: true  # default; honors the root .gitignore
```

`bullseye.json` (same keys) is still read as a deprecated fallback. Having both in one directory is an error. Unknown keys, malformed values and links are rejected rather than ignored.

**Which files are analyzed** (one shared filter for CLI, MCP and the analyzer plugin; later layers can negate earlier ones with `!`):

1. Fixed floor, not overridable: `.dart_tool`, `build`, `.bullseye`, `.unslop`, `.git`, `node_modules`, `vendor` directories, non-`.dart` files and `*.g.dart`.
2. Root `.gitignore` (unless `useGitignore: false`).
3. Root `.bullseyeignore` (gitignore syntax).
4. `exclude` patterns from the root `bullseye.yaml`.

Limits: only root-level ignore files and `exclude`/`useGitignore` are read (nested `bullseye.yaml` files may set rules only). As in git, a `!` pattern cannot re-include a file inside an excluded directory. Patterns are bounded (1,024 characters, 10,000 patterns, 1 MiB per file); `..` segments, NUL and lone backslashes are errors. Ignore files must be regular files, not symlinks.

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
| [`bullseye_cli`](packages/bullseye_cli) | CLI and assembled domain registry. |
| [`bullseye_mcp`](packages/bullseye_mcp) | MCP transport and workspace access. |

To add a domain, add its pubspec dependency and registration entry in [bullseye_plugins.yaml](packages/bullseye_cli/lib/bullseye_plugins.yaml), then regenerate the registry with the build command.

## Analysis guarantees and limits

- The parser uses Dart analyzer syntax trees, but does **not** currently resolve symbols against the target SDK or dependencies. Cross-file name matches and pattern-based findings are heuristic.
- Workspace scans (`map`, `brief`, `query`, `findings`) and the analyzer plugin share one file filter: built-in skips (`.dart_tool`, `build`, `.bullseye`, `.unslop`, `.git`, `node_modules`, `vendor`), `*.g.dart`, the root `.gitignore`, `.bullseyeignore` and `exclude` globs from `bullseye.yaml` (see above). Generated `*.g.dart` files are excluded from the graph and findings even when they contain architectural issues; audit the generator or source input directly.
- Flutter UI guards (`logic.await_setstate_without_mounted`, `ux.exception_string`, and `.w`/`.sp` in `ux.screenutil`) gate on `package:flutter/`, `package:material_ui/`, or `package:cupertino_ui/` imports or syntax-level widget/state supertypes. `logic.await_setstate_without_mounted` and `state.double_owner` are scoped per `State`/`ConsumerState` class body, and `logic.fake_delay`/`logic.empty_catch` skip `test/` and `integration_test/` paths.
- Queries use current inputs. The MCP process reuses exact-match parsed source; graph projections and findings are rebuilt rather than incrementally persisted.
- The local server canonicalizes paths, does not traverse directory links, and rejects symlinked output paths. Tool arguments cannot grant additional workspace access. This is not an OS sandbox; isolate untrusted or concurrently modified workspaces at the OS level.
- Findings are evidence for review, not a guarantee that code is correct or secure. No claim of measured token savings or review accuracy is made.

## Flutter Unslop

*Hit the screen you meant.*

The [Flutter Unslop skill](skills/flutter-unslop) applies Bullseye to state, logic, layout, and visual quality. A small [theme demo](demo) illustrates the design direction. The [route board](examples) is that screen twice: [before](examples/before) is what agents emit, [after](examples/after) is the sealed union on one Riverpod owner. Both enable the analyzer plugin. Dart CI maps them. Flutter 3.50 or newer is required for the Flutter examples and demo. CI also verifies those projects on the stable Flutter channel.

<p>
  <img alt="Before. Purple seed, a greeting, a glass card." src="examples/screenshots/before.png" width="280">
  <img alt="After. The day, the list, and the bar stays up." src="examples/screenshots/after.png" width="280">
</p>

Screenshots are widget tests of the two apps ([before](examples/before/test/screenshot_test.dart), [after](examples/after/test/screenshot_test.dart)), at a 390 by 844 phone. Poppins is bundled in the before app so the template font paints offline. See [OFL.txt](examples/before/assets/fonts/OFL.txt).

### Example output

From the repo root, after `dart run melos run build`:

```text
$ ./build/bullseye map examples/before
mapped 3 files, 6 types, 34 slop hits
stack: riverpod
owner: Notifier of the sealed union, ConsumerWidget view

$ ./build/bullseye map examples/after
mapped 4 files, 14 types, 0 slop hits
stack: riverpod
owner: Notifier of the sealed union, ConsumerWidget view

$ ./build/bullseye query RouteBoardReady examples/after
RouteBoardReady [class] lib/route_board.dart:18
  mods: final
  <- contains lib/route_board.dart
  -> extends RouteBoardState (lib/route_board.dart:3)
  <- ref lib/route_board_controller.dart
```

The before brief tells you not to open the repo. It names the owner, lists where to read, and estimates the scan against the source:

```text
Sources: 3 dart files, 199 lines, about 2388 tokens if read whole.
Stack: riverpod.
State owner to use: Notifier of the sealed union, ConsumerWidget view.
About 1104 tokens of scan text versus 2388 of source.
```

The after brief has nothing to open:

```text
Sources: 4 dart files, 428 lines, about 5136 tokens if read whole.
Stack: riverpod.
State owner to use: Notifier of the sealed union, ConsumerWidget view.

## Slop

0 hits. Fix state first, then logic, then UX.

## Read

No file needs to be opened for slop.

About 12 tokens of scan text versus 5136 of source.
```

Those token lines are the tool's own estimate for these files, not a benchmark.

<details>
<summary><code>examples/before</code> scan, 34 hits</summary>

```text
# Scan

## state (9)
- state.flag_soup lib/route_board_screen.dart:39 — Replace the flag with a sealed subtype. Loading and failure carry only their own data.
- state.flag_soup lib/route_board_screen.dart:40 — Replace the flag with a sealed subtype. Loading and failure carry only their own data.
- state.controller_in_build lib/route_board_screen.dart:63 — Create it in initState and dispose it. A build method that constructs it leaks and resets the cursor.
- state.future_builder lib/route_board_screen.dart:72 — The screen mode is a sealed union on an owner, not a builder widget.
- state.double_owner lib/route_board_screen.dart:1 — One owner. The notifier, bloc, cubit, or ChangeNotifier holds the union. The widget does not also setState a copy of it.
- state.riverpod.state_provider lib/route_board_screen.dart:15 — A Notifier holds the sealed union. StateProvider is a single value, which becomes flag soup.
- state.riverpod.family_without_autodispose lib/route_board_screen.dart:18 — Family providers for a screen id are autoDispose, unless a documented cache must outlive the screen.
- state.async_value_and_union lib/route_board_screen.dart:65 — Do not wrap a union that already has loading and failed in AsyncValue. Pick the union.
- state.riverpod.watch_in_callback lib/route_board_screen.dart:104 — ref.watch in build. ref.read of the notifier inside the callback.

## logic (7)
- logic.fake_delay lib/route_board_screen.dart:10 — Wait on the real load. A delay exists so a spinner can be seen.
- logic.fake_delay lib/route_board_screen.dart:50 — Wait on the real load. A delay exists so a spinner can be seen.
- logic.empty_catch lib/route_board_screen.dart:53 — The failed arm of the union, or rethrow. An empty catch hides the failure.
- logic.print lib/route_board_screen.dart:69 — Remove it. Logs are not a UI.
- logic.fake_delay lib/route_board_screen.dart:73 — Wait on the real load. A delay exists so a spinner can be seen.
- logic.empty_catch lib/route_board_screen.dart:110 — The failed arm of the union, or rethrow. An empty catch hides the failure.
- logic.await_setstate_without_mounted lib/route_board_screen.dart:1 — After every await, return if the state is not mounted, then setState the next subtype.

## ux (18)
- ux.screenutil lib/main.dart:3 — Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.
- ux.screenutil lib/main.dart:19 — Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.
- ux.purple_seed lib/main.dart:26 — One accent from the product. Purple is the Material template, not a brand.
- ux.template_font lib/main.dart:27 — Use the family the direction names, usually the theme.
- ux.screenutil lib/route_board_screen.dart:5 — Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.
- ux.media_query_size lib/route_board_screen.dart:67 — Use the constraint you were given, or MediaQuery.sizeOf when size is really the input.
- ux.screenutil lib/route_board_screen.dart:82 — Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.
- ux.greeting lib/route_board_screen.dart:82 — The title is the page or the period.
- ux.emoji_icon lib/route_board_screen.dart:82 — Emoji is not an icon. Use the one icon family, or none.
- ux.screenutil lib/route_board_screen.dart:91 — Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.
- ux.shrink_wrap lib/route_board_screen.dart:93 — Give the list a bounded viewport. shrinkWrap is an overflow hack, not a layout.
- ux.exception_string lib/route_board_screen.dart:111 — One sentence the person can act on, plus a retry. Never the exception text.
- ux.fullscreen_spinner lib/route_board_screen.dart:77 — If this replaces the scaffold, keep the bar and mark the region. A refresh must not clear the page.
- ux.heavy_type lib/route_board_screen.dart:82 — Weight 400 or 500. Hierarchy comes from size and color.
- ux.template_font lib/route_board_screen.dart:82 — Use the family the direction names, usually the theme.
- ux.glass lib/route_board_screen.dart:85 — A raised surface and a hairline. Blur is the Material template.
- ux.material.card_elevation lib/route_board_screen.dart:88 — A hairline, or no shadow. Elevation is not hierarchy.
- ux.purple_seed lib/route_board_screen.dart:89 — One accent from the product. Purple is the Material template, not a brand.
```

</details>

`examples/after` scan is empty: state 0, logic 0, ux 0.

The skill in [`skills/flutter-unslop`](skills/flutter-unslop) is adapted from [unslop](https://github.com/heydamir/unslop) by Damir Sokolovsky (@heydamir) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [NOTICE.md](NOTICE.md) for attribution and a summary of changes.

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

## License

Bullseye source code and Dart packages are licensed under the [MIT License](LICENSE) (`Copyright (c) 2026 Milestones Media Group LLC`).

Third-party and adapted works retain their respective licenses:
- [`skills/flutter-unslop`](skills/flutter-unslop): [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) (see [NOTICE.md](NOTICE.md)).
- [`examples/before/assets/fonts`](examples/before/assets/fonts/OFL.txt): Poppins font under [SIL Open Font License 1.1](examples/before/assets/fonts/OFL.txt).

---

Bullseye · Milestones Media Group
