# Riverpod

The notifier is the owner. Its type parameter is the sealed union. The widget is a `ConsumerWidget` that switches on `ref.watch`.

Do:

- Return the first subtype from `build`. Assign the next subtype after an `await`, or from an intent.
- `ref.watch` the union in `build`. `ref.read` the notifier inside a callback.
- `autoDispose` unless a documented cache must outlive the screen. `family` when the screen takes an id. Dispose bumps the generation so a dead provider drops a stale fetch.
- `ref.watch(provider.select(...))` when one field of a ready subtype is the only thing a child needs.

Do not:

- Wrap the union in `AsyncValue`. That is a second state machine.
- Use `StateProvider` or `StateNotifierProvider` for a screen mode.
- Call `ref.watch` under an `if`, or inside `onPressed`.
- Put every screen in one `AppNotifier`.
- Keep a copy of the union in a `State` field, or in `useState`.
- Assign `state` synchronously inside `build`.
- `ref.read` the union during `build` and expect the widget to rebuild.
