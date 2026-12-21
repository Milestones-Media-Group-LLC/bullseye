# Harness

The harness is two servers. Neither one is a fallback for the other.

| | Official Dart MCP | Bullseye |
|---|---|---|
| Start | `dart mcp-server` | `packages/bullseye_mcp` |
| Owns | The language and the running app | The screen |
| Use it for | `analyze_files`, fixes, format, symbol resolution and docs, pub and pub.dev, tests, the widget tree | `bullseye_map`, `bullseye_query`, `bullseye_findings` |
| Do not use it for | Which state package owns a screen, or whether the screen is a template | Formatting, pub, symbol lookup, or driving a running app |

`mcp.json` registers both. Enable the analyzer plugin in the app under work, not in this repo:

```yaml
plugins:
  bullseye_plugin:
    path: packages/bullseye_plugin
```

Restart the analysis server after that. Bullseye warnings then arrive inside `analyze_files` and `dart analyze`. A hit is `bullseye/<rule_with_underscores>`, so `state.flag_soup` is `bullseye/state_flag_soup`. Do not call Bullseye to rediscover a warning the Dart server already returned.

`bullseye_analyze` and `bullseye_test` are for a machine log or a JSON reporter you already have, when you need the short form. If the Dart server returned a short result, stop. Do not paste it into Bullseye.

`melos.flutter_import_in_dart_package` compares member pubspecs. The analyzer sees one file, so that finding stays on `bullseye_map`.

The agent does not start by reading the repo.

## Bullseye tools

- `bullseye_map` on the project root. Read the text it returns. That is the brief.
- `bullseye_query` with the type you are about to change.
- `bullseye_findings` when you need the versioned graph, not a diagnostic list.
- `bullseye_analyze` with `dart analyze --format=machine` output, only as a collapse step.
- `bullseye_test` with `dart test --reporter json` output, only as a collapse step.

From a shell, the same commands are:

```
dart run packages/bullseye_cli/bin/bullseye.dart map .
dart run packages/bullseye_cli/bin/bullseye.dart query RouteBoardState .
```

Or, after `dart run tool/build.dart`:

```
build/bullseye map .
build/bullseye-mcp
```

`map` writes `.bullseye/graph.json`, `.bullseye/brief.md`, and `.bullseye/scan.md`. The brief is the only document you read end to end. It names the stack, the state owner to use, the hub types, and the misses with a one-line fix. The Read section is the only file list you may open, and only at the listed lines.

The owner line is one of: StatefulWidget, Riverpod `Notifier`, GetX `update()`, BLoC or Cubit, Provider `ChangeNotifier`. If the brief names more than one package, match the nearest screen. Do not mix them. The shapes are in [state.md](state.md).

## Packages

Core never imports Flutter. Material rules run only on files that import Material. Cupertino rules run only on files that import Cupertino. Each state tool is a plugin with its own scanner and a `patterns.md` the regex cannot express. Read the one that matches the brief, not all of them.

| Package | Read when |
|---|---|
| `bullseye_core` | Graph, brief, analyzer and test logs. |
| `bullseye_flutter` | Framework hits: builders, controllers, screenutil, shrinkWrap. |
| `bullseye_material` | The file imports `package:flutter/material.dart`. |
| `bullseye_cupertino` | The file imports `package:flutter/cupertino.dart`. |
| `bullseye_riverpod` | Brief says Riverpod. `packages/bullseye_riverpod/patterns.md`. |
| `bullseye_getx` | Brief says GetX. `packages/bullseye_getx/patterns.md`. |
| `bullseye_bloc` | Brief says BLoC or Cubit. `packages/bullseye_bloc/patterns.md`. |
| `bullseye_provider` | Brief says Provider. `packages/bullseye_provider/patterns.md`. |
| `bullseye_melos` | The app itself is a Melos workspace. |
| `bullseye_plugin` | The analysis server plugin. Same file-level rules, inside `dart analyze`. |
| `bullseye` | The CLI. |
| `bullseye_mcp` | The MCP server. |

`bullseye_builder` turns `packages/bullseye_cli/lib/bullseye_plugins.yaml` into the registry the binary imports. A new domain is a package, a pubspec dependency, and one yaml line. Do not hand-edit `registry.g.dart`. The analyzer plugin reads that same registry.

## Logs

Do not paste `dart analyze` or `flutter test` output into the conversation. Prefer the Dart MCP. Pass a machine log to `bullseye_analyze` and the JSON reporter to `bullseye_test` only to collapse them. The analyze summary groups by diagnostic code and shows three locations. The test summary prints failing tests, the first stack frame, and the assertion. Passing tests are a count.

## What the graph is for

- Unslop state: follow the owner in the brief. Query the sealed type and its subtypes before editing the view. Deeper do and do-not for that owner is the matching `patterns.md`.
- Unslop logic: hits under `logic.` are races, swallowed errors, `setState` after `await` without `mounted`, a bloc that emits after `await` without `emit.isDone`, and controllers constructed in `build`.
- Unslop UX: hits under `ux.` are the template look. Material and Cupertino are separate. Concrete before-and-after shapes are in [antipatterns.md](antipatterns.md).

Re-run `bullseye_map` after a pass. The next brief should have fewer hits. Do not reread files whose hits are gone.
