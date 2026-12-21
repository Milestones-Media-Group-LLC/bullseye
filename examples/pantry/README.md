# Pantry

A pantry tracker written by an agent with Bullseye in the loop: `bullseye_map` before the first file, the analyzer plugin in `flutter analyze` and the Dart MCP, and `bullseye_test` on the test log. It is the current-toolchain counterpart to the route board: Flutter 3.50, which imports Material from `package:material_ui`, and Riverpod 3.

`PantryState` is the screen: loading, failed, empty, or ready with a filter and an optional notice. `PantryController` is a Riverpod 3 `Notifier` that owns it and checks `ref.mounted` after every await. `PantryView` switches exhaustively. The add sheet owns only its form fields.

The repository's latency is deliberate, so the loading and failed screens are reachable. It is accepted with `// ignore: bullseye_plugin/logic_fake_delay`, which the plugin, the CLI and the MCP all honor. A map of this directory has no hits.

To run it, see [examples/README.md](../README.md).
