# Route board

The same screen, twice. [Before](before) is the route board an agent emits from training data. [After](after) is that screen under State Driven Design: one sealed union, one Riverpod owner, a view that only switches.

<p>
  <img alt="Before" src="screenshots/before.png" width="280">
  <img alt="After" src="screenshots/after.png" width="280">
</p>

The root [README](../README.md) has the `bullseye map`, `brief`, and `query` output for both trees.

[Pantry](pantry) is a second app, written by an agent with Bullseye in the loop on Flutter 3.50 and Riverpod 3. It is held to the same standard as the after app: no hits.

Both apps enable `bullseye_plugin`. The Dart CI does not run Flutter. It maps both trees from [`examples_test.dart`](../packages/bullseye_cli/test/examples_test.dart) and requires the before app to hit the rules below and the after app to hit none.

## Map them

From the repo root, after `dart run melos run build`:

```sh
./build/bullseye map examples/before
./build/bullseye map examples/after
./build/bullseye query RouteBoardReady examples/after
```

`examples/before/.bullseye/scan.md` is the miss list. `examples/after/.bullseye/scan.md` is empty. Read the brief before opening a second file.

## Run them

Flutter is required to look at the screens. The packages are not Melos members. From either app directory:

```sh
flutter create . --platforms=web,android,ios
flutter pub get
flutter run
```

`flutter analyze` reports `bullseye/<rule>` in the before app. The after app stays quiet. Restart the analysis server the first time the plugin is enabled.

## What changes

| | Before | After |
| --- | --- | --- |
| Owner | `bool isLoading`, `bool hasError`, a `StateProvider`, a `FutureProvider`, and `setState` | `RouteBoardController`, an `AutoDisposeFamilyNotifier` of `RouteBoardState` |
| View | `FutureBuilder`, a spinner that replaces the page, `TextEditingController()` inside `build` | `RouteBoardView`, exhaustive `switch`, the bar stays up while loading |
| Refresh | Another `Future.delayed` | `RouteBoardReady.refreshing`. The list stays. |
| Look | Purple seed, Poppins, "Welcome back", a blurred card | Graphite, the day under the title, a hairline, weight 400 and 500 |

Rules the before app is expected to raise:

`state.flag_soup`, `state.double_owner`, `state.future_builder`, `state.controller_in_build`, `state.async_value_and_union`, `state.riverpod.state_provider`, `state.riverpod.watch_in_callback`, `state.riverpod.family_without_autodispose`, `logic.empty_catch`, `logic.print`, `logic.fake_delay`, `logic.await_setstate_without_mounted`, `ux.purple_seed`, `ux.template_font`, `ux.greeting`, `ux.emoji_icon`, `ux.fullscreen_spinner`, `ux.heavy_type`, `ux.glass`, `ux.material.card_elevation`, `ux.screenutil`, `ux.shrink_wrap`, `ux.exception_string`, `ux.media_query_size`.
