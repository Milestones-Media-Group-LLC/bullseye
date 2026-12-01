# Provider

A `ChangeNotifier` holds one field, the sealed union. `notifyListeners()` runs after assigning a new subtype. `Consumer` or `context.watch` draws the switch.

Do:

- Let `ChangeNotifierProvider` create and dispose the model.
- `context.watch` in `build`. `context.read` in a callback.
- One model per screen.

Do not:

- `class AppState extends ChangeNotifier` that owns every screen.
- `bool isLoading` beside a nullable list on the model.
- Mutate `state.routes.add(...)` and then notify. Assign a new object.
- `Provider.of` inside `initState` without `listen: false`.
- Construct the model in `build`.
- Also keep the union in a `StatefulWidget`.
