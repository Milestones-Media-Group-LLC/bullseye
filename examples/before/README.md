# Before

The route board with a flag for every mode, three Riverpod types, and `setState` on top. Purple seed, Poppins, a greeting, a glass card.

This is the screen Bullseye is for. `analysis_options.yaml` enables `bullseye_plugin`. Map it from the repo root with `./build/bullseye map examples/before`.

Two lines are marked `dart format off`. The emoji rule and `state.riverpod.watch_in_callback` match a single line, and the formatter would split them.

Poppins is bundled under `assets/fonts/` (SIL Open Font License, [OFL.txt](assets/fonts/OFL.txt)) so `google_fonts` can paint the template face without a network fetch. `flutter test test/screenshot_test.dart` rewrites [the screenshot](../screenshots/before.png).

To run it, see [examples/README.md](../README.md).
