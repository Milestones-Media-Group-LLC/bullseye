# Harness

The harness is Bullseye. It is a Melos workspace in `bullseye/`. Each domain is its own package. The CLI and the MCP server only assemble them. The agent does not start by reading the repo.

Prefer the MCP tools when the client has Bullseye registered (`bullseye/mcp.json`):

- `bullseye_map` on the project root. Read the text it returns. That is the brief.
- `bullseye_query` with the type you are about to change.
- `bullseye_analyze` with `dart analyze --format=machine` output.
- `bullseye_test` with `dart test --reporter json` output.

From a shell, the same commands are:

```
dart run bullseye/packages/bullseye/bin/bullseye.dart map .
dart run bullseye/packages/bullseye/bin/bullseye.dart query RouteBoardState .
```

Or, after `dart run tool/build.dart` inside `bullseye/`:

```
bullseye/build/bullseye map .
bullseye/build/bullseye-mcp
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
| `bullseye` | The CLI. |
| `bullseye_mcp` | The MCP server. |

`bullseye_builder` turns `packages/bullseye/lib/bullseye_plugins.yaml` into the registry the binary imports. A new domain is a package, a pubspec dependency, and one yaml line. Do not hand-edit `registry.g.dart`.

## Logs

Do not paste `dart analyze` or `flutter test` output into the conversation. Pass the machine log to `bullseye_analyze` and the JSON reporter to `bullseye_test`. The analyze summary groups by diagnostic code and shows three locations. The test summary prints failing tests, the first stack frame, and the assertion. Passing tests are a count.

## What the graph is for

- Unslop state: follow the owner in the brief. Query the sealed type and its subtypes before editing the view. Deeper do and do-not for that owner is the matching `patterns.md`.
- Unslop logic: hits under `logic.` are races, swallowed errors, `setState` after `await` without `mounted`, a bloc that emits after `await` without `emit.isDone`, and controllers constructed in `build`.
- Unslop UX: hits under `ux.` are the template look. Material and Cupertino are separate. Concrete before-and-after shapes are in [antipatterns.md](antipatterns.md).

Re-run `bullseye_map` after a pass. The next brief should have fewer hits. Do not reread files whose hits are gone.
