# Bullseye

The Flutter Unslop skill lives in [skills/flutter-unslop](skills/flutter-unslop). It is adapted from unslop by Damir Sokolovsky (@heydamir), CC BY 4.0. A small theme demo is in [demo](demo).

Hit the screen you meant.

Bullseye is a Melos workspace. Each domain is a package. The binary only assembles them. A build_runner hook reads `lib/bullseye_plugins.yaml` and generates the registry the executable imports.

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
