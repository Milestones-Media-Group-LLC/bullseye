# After

The same route board. `RouteBoardState` is the screen. `RouteBoardController` owns it. `RouteBoardView` switches exhaustively and does not load.

Sunday is an empty day, so the empty arm is reachable. Refresh keeps the list and sets `refreshing` on `RouteBoardReady`.

`analysis_options.yaml` enables `bullseye_plugin`. A map of this directory has no hits. Query `RouteBoardReady` before opening a second file.

`flutter test test/screenshot_test.dart` rewrites [the screenshot](../screenshots/after.png).

To run it, see [examples/README.md](../README.md).
