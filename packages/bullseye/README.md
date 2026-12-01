# bullseye

The CLI half of Bullseye.

```
dart run bin/bullseye.dart map .
dart run bin/bullseye.dart brief .
dart run bin/bullseye.dart query RouteBoardReady .
dart analyze --format=machine | dart run bin/bullseye.dart analyze -
dart test --reporter json | dart run bin/bullseye.dart test -
```

`map` writes `.bullseye/brief.md`, `.bullseye/scan.md`, and `.bullseye/graph.json`. Read the brief. Query a type before opening another file.

The scan fixtures in `fixtures/` are the concrete misses: flag soup, a bloc that still uses `mapEventToState`, a god `AppState`, a controller constructed in `build`.
