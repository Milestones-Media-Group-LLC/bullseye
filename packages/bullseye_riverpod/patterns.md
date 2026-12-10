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

## Riverpod 3

`flutter pub add flutter_riverpod` installs 3.x. [examples/after](../../examples/after) pins 2.x; [examples/pantry](../../examples/pantry) is the same shape on 3.x.

- `Notifier` covers what `AutoDisposeNotifier`, `FamilyNotifier` and `AutoDisposeFamilyNotifier` did. Write `NotifierProvider.autoDispose<C, S>(C.new)`, and for a family give the notifier a constructor that takes the argument.
- `StateProvider`, `StateNotifierProvider` and `ChangeNotifierProvider` live in `package:flutter_riverpod/legacy.dart`. Importing it for a screen mode is the same miss as before.
- Ref and notifier methods throw after the provider is disposed. After every `await` in the notifier, `if (!ref.mounted) return;` before assigning `state`. `ref.mounted` covers disposal only; keep a generation counter when a newer load can overtake an older one.
- An optimistic change that rolls back after a failed save must first check the item still holds the value it wrote. Otherwise a slow failure undoes a newer change that succeeded.
