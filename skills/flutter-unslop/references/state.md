# State

The screen mode is a sealed union. Stateless, Stateful, Riverpod, GetX, BLoC, and Provider are only different owners of that same union. The view does not change when the owner changes.

Do not stack owners. A `StatefulWidget` that also watches a `Notifier` that also flips `.obs` flags will drift, and the UI will show a combination nobody designed.

## The union

One subtype per mutually exclusive thing a person can see. Data lives only on the subtype that has it.

Two facts that are true at once are fields, not modes. A list that stays up during refresh is still `Ready`, with `refreshing: true`. A chart that loads inside a ready dashboard is a nested sealed type on that subtype, not a boolean and not another top-level mode.

Name subtypes for the product. `ShiftOpen`, `RoutePreview`, `InboxReady`. Not `SuccessState`. A reusable `Loading | Empty | Error | Data` base is the next template. Do not write one.

```dart
sealed class RouteBoardState {
  const RouteBoardState();
}

final class RouteBoardLoading extends RouteBoardState {
  const RouteBoardLoading();
}

final class RouteBoardEmpty extends RouteBoardState {
  const RouteBoardEmpty({required this.day});
  final DateTime day;
}

final class RouteBoardReady extends RouteBoardState {
  const RouteBoardReady({
    required this.day,
    required this.routes,
    required this.filter,
    this.refreshing = false,
  });

  final DateTime day;
  final List<RouteStop> routes;
  final RouteFilter filter;
  final bool refreshing;
}

final class RouteBoardFailed extends RouteBoardState {
  const RouteBoardFailed({required this.day, required this.message});

  final DateTime day;
  final String message;
}

enum RouteFilter { open, done }

class RouteStop {
  const RouteStop({required this.id, required this.label, required this.done});

  final String id;
  final String label;
  final bool done;
}
```

Before writing a widget, write the transitions. If it is not in the table, the owner does not do it.

| From | Intent | To |
|---|---|---|
| any, except a refresh of ready | open, retry | loading, then empty, ready, or failed |
| ready | refresh | ready with `refreshing: true`, then ready or the previous ready if the fetch fails |
| ready | set filter | ready with the new filter |
| loading, empty, failed | set filter | ignore |

A late response must not overwrite a newer one. Keep a generation counter (or cancel the previous call) and drop stale results. This applies to every owner below.

## The view

Always a `StatelessWidget`. It receives the union and the intents. It switches exhaustively. It does not load, and it does not call `setState`.

```dart
class RouteBoardView extends StatelessWidget {
  const RouteBoardView({
    required this.state,
    required this.onRetry,
    required this.onRefresh,
    required this.onFilter,
    super.key,
  });

  final RouteBoardState state;
  final VoidCallback onRetry;
  final VoidCallback onRefresh;
  final ValueChanged<RouteFilter> onFilter;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      RouteBoardLoading() => const RouteBoardLoadingView(),
      RouteBoardEmpty(:final day) => RouteBoardEmptyView(day: day, onRetry: onRetry),
      RouteBoardReady(:final routes, :final filter, :final refreshing) =>
        RouteBoardReadyView(
          routes: routes,
          filter: filter,
          refreshing: refreshing,
          onRefresh: onRefresh,
          onFilter: onFilter,
        ),
      RouteBoardFailed(:final message) =>
        RouteBoardFailedView(message: message, onRetry: onRetry),
    };
  }
}
```

No `default`. No `_`. Adding a subtype must break the build until a person designs that screen.

Test the view by pumping each subtype. You do not need a package to test the UI.

## Pick an owner

| Project | Owner | View |
|---|---|---|
| No state package, caller already has the union | Pass it into the stateless view | `StatelessWidget` |
| No state package, this screen loads itself | `StatefulWidget` | stateless child |
| `flutter_riverpod` and nearby screens use it | `Notifier<Union>` | `ConsumerWidget` |
| Same, and the screen needs a `TextEditingController`, `FocusNode`, `TabController`, or `AnimationController` | the same notifier | `ConsumerStatefulWidget` shell, stateless child |
| `get` and nearby screens use it | `GetxController` + `update()` | `StatelessWidget` + `GetBuilder` |
| Same, with a local controller | the same `GetxController` | `GetBuilder` parent, small `StatefulWidget` child for that resource |
| `flutter_bloc` or `bloc`, and nearby screens use it | `Bloc` or `Cubit` of the union | `StatelessWidget` + `BlocBuilder` |
| Same, with a local controller | the same bloc | `BlocBuilder` parent, small `StatefulWidget` child for that resource |
| `provider`, and nearby screens use it | `ChangeNotifier` holding the union | `StatelessWidget` + `Consumer` |
| Same, with a local controller | the same notifier | `Consumer` parent, small `StatefulWidget` child for that resource |

Local resources are not screen modes. Do not put a `TextEditingController` inside the sealed union. Do not mirror every keystroke into the union unless another widget reads it. Commit the text as an intent.

## StatelessWidget

Use this when some parent already owns the union: a route, a test, a `StatefulWidget`, a notifier, or a `GetxController`.

The stateless screen does not fetch, does not hold a generation counter, and does not construct a controller. If it needs to, it is the wrong owner. Upgrade to one of the owners below. Do not hide the mode in a static field so the widget can stay stateless.

Callbacks are intents, not a second state API. `onRetry`, `onRefresh`, `onFilter`. Not `onLoadingChanged(bool)`.

## StatefulWidget

Use this when the project has no Riverpod, GetX, BLoC, or Provider, and this screen owns the load.

The `State` class stores one field, the union. It performs the transitions. `setState` only assigns a new subtype. After every `await`, return if `!mounted`. The `build` method is the stateless view, or a one-line call to it.

```dart
class RouteBoardScreen extends StatefulWidget {
  const RouteBoardScreen({required this.day, super.key});

  final DateTime day;

  @override
  State<RouteBoardScreen> createState() => _RouteBoardScreenState();
}

class _RouteBoardScreenState extends State<RouteBoardScreen> {
  final _repo = const RouteBoardRepo();
  var _generation = 0;
  late RouteBoardState _state;

  @override
  void initState() {
    super.initState();
    _state = const RouteBoardLoading();
    _load();
  }

  Future<void> _load() async {
    final ticket = ++_generation;
    setState(() => _state = const RouteBoardLoading());
    await _fetch(ticket, refreshing: false);
  }

  Future<void> _refresh() async {
    final current = _state;
    if (current is! RouteBoardReady) return;
    final ticket = ++_generation;
    setState(() => _state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: current.filter,
      refreshing: true,
    ));
    await _fetch(ticket, refreshing: true, keep: current);
  }

  Future<void> _fetch(
    int ticket, {
    required bool refreshing,
    RouteBoardReady? keep,
  }) async {
    try {
      final routes = await _repo.fetch(widget.day);
      if (!mounted || ticket != _generation) return;
      setState(() {
        _state = routes.isEmpty
            ? RouteBoardEmpty(day: widget.day)
            : RouteBoardReady(
                day: widget.day,
                routes: routes,
                filter: keep?.filter ?? RouteFilter.open,
              );
      });
    } catch (error) {
      if (!mounted || ticket != _generation) return;
      setState(() {
        _state = refreshing && keep != null
            ? keep
            : RouteBoardFailed(day: widget.day, message: 'Could not load routes');
      });
    }
  }

  void _setFilter(RouteFilter filter) {
    final current = _state;
    if (current is! RouteBoardReady) return;
    setState(() => _state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: filter,
      refreshing: current.refreshing,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return RouteBoardView(
      state: _state,
      onRetry: _load,
      onRefresh: _refresh,
      onFilter: _setFilter,
    );
  }
}
```

Do not grow this `State` into the page. Text controllers, if added later, are created in `initState` and disposed. They are not a reason to put the screen mode somewhere else.

## Riverpod

Use this only when `flutter_riverpod` is already a dependency and the surrounding code uses it.

The notifier is the owner. The widget is a `ConsumerWidget`. Do not also keep the union in a `State` field.

```dart
final routeBoardProvider = NotifierProvider.autoDispose
    .family<RouteBoardController, RouteBoardState, DateTime>(
  RouteBoardController.new,
);

class RouteBoardController extends AutoDisposeFamilyNotifier<RouteBoardState, DateTime> {
  final _repo = const RouteBoardRepo();
  var _generation = 0;

  @override
  RouteBoardState build(DateTime day) {
    ref.onDispose(() => _generation++);
    Future<void>(() => load());
    return const RouteBoardLoading();
  }

  Future<void> load() => _fetch(refreshing: false);

  Future<void> refresh() async {
    final current = state;
    if (current is! RouteBoardReady) return;
    state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: current.filter,
      refreshing: true,
    );
    await _fetch(refreshing: true, keep: current);
  }

  void setFilter(RouteFilter filter) {
    final current = state;
    if (current is! RouteBoardReady) return;
    state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: filter,
      refreshing: current.refreshing,
    );
  }

  Future<void> _fetch({required bool refreshing, RouteBoardReady? keep}) async {
    final ticket = ++_generation;
    final day = arg;
    try {
      final routes = await _repo.fetch(day);
      if (ticket != _generation) return;
      state = routes.isEmpty
          ? RouteBoardEmpty(day: day)
          : RouteBoardReady(
              day: day,
              routes: routes,
              filter: keep?.filter ?? RouteFilter.open,
            );
    } catch (error) {
      if (ticket != _generation) return;
      state = refreshing && keep != null
          ? keep
          : RouteBoardFailed(day: day, message: 'Could not load routes');
    }
  }
}

class RouteBoardScreen extends ConsumerWidget {
  const RouteBoardScreen({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(routeBoardProvider(day));
    final controller = ref.read(routeBoardProvider(day).notifier);
    return RouteBoardView(
      state: state,
      onRetry: controller.load,
      onRefresh: controller.refresh,
      onFilter: controller.setFilter,
    );
  }
}
```

Rules that Riverpod code in the wild breaks:

- Do not assign `state` synchronously inside `build`. Return the initial subtype. Assign later, after an `await` or from an intent.
- `ref.watch` in `build` for the union. `ref.read` of the notifier inside a callback. Never `ref.watch` inside a callback or under an `if` that sometimes skips it.
- `autoDispose` unless a documented cache must outlive the screen. `family` when the screen takes an id or a day. Dispose bumps the generation so a dead provider does not apply a stale fetch.
- Do not wrap the union in `AsyncValue`. That is a second state machine (`AsyncLoading` plus `RouteBoardLoading`). Pick the union.
- Do not put the whole app in one `StateProvider`. One notifier per screen mode.
- A `ConsumerStatefulWidget` is only for local resources. `initState` creates them, `dispose` releases them, `build` still switches on `ref.watch`. The union is not a field on that `State`.

## GetX

Use this only when `get` is already a dependency and the surrounding code uses it.

Prefer a plain field and `update()` with `GetBuilder`. The thing you replace is the whole union. Do not declare `final loading = false.obs`, `final items = <T>[].obs`, and `final error = RxnString()`. That is the boolean soup again, with extra rebuilds.

`Rx<RouteBoardState>` plus `Obx` is allowed only when a subtree must track the union without rebuilding the `GetBuilder` scope. The reactive value is still the whole union. Do not mix `Obx` and `GetBuilder` on the same state.

```dart
class RouteBoardController extends GetxController {
  RouteBoardController({required this.day, this.repo = const RouteBoardRepo()});

  final DateTime day;
  final RouteBoardRepo repo;
  var _generation = 0;
  RouteBoardState state = const RouteBoardLoading();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    _generation++;
    super.onClose();
  }

  Future<void> load() async {
    final ticket = ++_generation;
    state = const RouteBoardLoading();
    update();
    await _fetch(ticket, refreshing: false);
  }

  Future<void> refresh() async {
    final current = state;
    if (current is! RouteBoardReady) return;
    final ticket = ++_generation;
    state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: current.filter,
      refreshing: true,
    );
    update();
    await _fetch(ticket, refreshing: true, keep: current);
  }

  void setFilter(RouteFilter filter) {
    final current = state;
    if (current is! RouteBoardReady) return;
    state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: filter,
      refreshing: current.refreshing,
    );
    update();
  }

  Future<void> _fetch(
    int ticket, {
    required bool refreshing,
    RouteBoardReady? keep,
  }) async {
    try {
      final routes = await repo.fetch(day);
      if (isClosed || ticket != _generation) return;
      state = routes.isEmpty
          ? RouteBoardEmpty(day: day)
          : RouteBoardReady(
              day: day,
              routes: routes,
              filter: keep?.filter ?? RouteFilter.open,
            );
    } catch (error) {
      if (isClosed || ticket != _generation) return;
      state = refreshing && keep != null
          ? keep
          : RouteBoardFailed(day: day, message: 'Could not load routes');
    }
    update();
  }
}

class RouteBoardScreen extends StatelessWidget {
  const RouteBoardScreen({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RouteBoardController>(
      init: RouteBoardController(day: day),
      builder: (controller) => RouteBoardView(
        state: controller.state,
        onRetry: controller.load,
        onRefresh: controller.refresh,
        onFilter: controller.setFilter,
      ),
    );
  }
}
```

GetX rules that experienced code still breaks:

- One registration. `GetBuilder(init:)` **or** a binding with `Get.lazyPut`, not both. `Get.put` inside `build` creates another controller on every rebuild.
- `GetView` assumes the controller is already registered. Do not also `init` it.
- Mutating `state.routes.add(...)` does nothing. Assign a new subtype, then `update()`. The list inside a subtype is immutable from the UI's point of view.
- `onClose` must invalidate in-flight work. Check `isClosed`.
- Navigation is not a state mode. Do not call `Get.to` from inside the `switch` to represent loading, empty, or failure. Those are arms of the view.
- `Get.snackbar`, `Get.dialog`, and `Get.context!` are not the design system. Errors that the person must see are an arm of the union. A snackbar is only for a result that does not change the screen.
- Do not keep the controller `permanent: true` across logout or account switch.

## BLoC

Use this only when `flutter_bloc` or `bloc` is already a dependency and the surrounding code uses it.

The bloc is the owner. Its state type is the sealed union. Events are the intents, and they are a second sealed type. The widget is a `StatelessWidget` with `BlocBuilder`. It does not also `setState` the mode.

Prefer a `Cubit` when the intents are method calls and nothing else listens to the event stream. Prefer a `Bloc` when those intents are worth naming, logging, or sending from more than one place. Do not use both for one screen.

```dart
sealed class RouteBoardEvent {
  const RouteBoardEvent();
}

final class RouteBoardOpened extends RouteBoardEvent {
  const RouteBoardOpened();
}

final class RouteBoardRefreshed extends RouteBoardEvent {
  const RouteBoardRefreshed();
}

final class RouteBoardFilterSet extends RouteBoardEvent {
  const RouteBoardFilterSet(this.filter);
  final RouteFilter filter;
}

class RouteBoardBloc extends Bloc<RouteBoardEvent, RouteBoardState> {
  RouteBoardBloc({required this.day, this.repo = const RouteBoardRepo()})
      : super(const RouteBoardLoading()) {
    on<RouteBoardOpened>(_onOpen);
    on<RouteBoardRefreshed>(_onRefresh);
    on<RouteBoardFilterSet>(_onFilter);
  }

  final DateTime day;
  final RouteBoardRepo repo;
  var _generation = 0;

  Future<void> _onOpen(RouteBoardOpened event, Emitter<RouteBoardState> emit) {
    return _fetch(emit, refreshing: false);
  }

  Future<void> _onRefresh(RouteBoardRefreshed event, Emitter<RouteBoardState> emit) async {
    final current = state;
    if (current is! RouteBoardReady) return;
    emit(RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: current.filter,
      refreshing: true,
    ));
    await _fetch(emit, refreshing: true, keep: current);
  }

  void _onFilter(RouteBoardFilterSet event, Emitter<RouteBoardState> emit) {
    final current = state;
    if (current is! RouteBoardReady) return;
    emit(RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: event.filter,
      refreshing: current.refreshing,
    ));
  }

  Future<void> _fetch(
    Emitter<RouteBoardState> emit, {
    required bool refreshing,
    RouteBoardReady? keep,
  }) async {
    final ticket = ++_generation;
    try {
      final routes = await repo.fetch(day);
      if (emit.isDone || ticket != _generation) return;
      emit(routes.isEmpty
          ? RouteBoardEmpty(day: day)
          : RouteBoardReady(
              day: day,
              routes: routes,
              filter: keep?.filter ?? RouteFilter.open,
            ));
    } catch (error) {
      if (emit.isDone || ticket != _generation) return;
      emit(refreshing && keep != null
          ? keep
          : RouteBoardFailed(day: day, message: 'Could not load routes'));
    }
  }
}

class RouteBoardScreen extends StatelessWidget {
  const RouteBoardScreen({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RouteBoardBloc(day: day)..add(const RouteBoardOpened()),
      child: BlocBuilder<RouteBoardBloc, RouteBoardState>(
        builder: (context, state) {
          final bloc = context.read<RouteBoardBloc>();
          return RouteBoardView(
            state: state,
            onRetry: () => bloc.add(const RouteBoardOpened()),
            onRefresh: () => bloc.add(const RouteBoardRefreshed()),
            onFilter: (filter) => bloc.add(RouteBoardFilterSet(filter)),
          );
        },
      ),
    );
  }
}
```

BLoC rules that production code still breaks:

- Do not keep `isLoading` on an `Equatable` state beside a nullable list. The union is the state. `props` lists the fields of one subtype, or you use a sealed type and no `props` at all.
- After every `await`, return if `emit.isDone`. A Cubit returns if `isClosed`. Then check the generation counter.
- Do not call `add` or `emit` while building. `create:` may add the opening event. A button callback may add. `build` may not.
- `BlocProvider` once, above this screen. Not also `Get.put`, a `Notifier`, and `setState` for the same union.
- `mapEventToState` is the old API. Register `on<Event>`.
- One bloc per screen. A `MultiBlocProvider` at the root that holds every screen is the god object again.
- `context.read` in the callback. `BlocBuilder` is the watch. Do not `context.watch` the bloc and also build a second copy of the list by hand.

## Provider

Use this only when `provider` is already a dependency and the surrounding code uses it.

A `ChangeNotifier` holds one field, the union. It calls `notifyListeners()` after assigning a new subtype. The view is a `Consumer` or `context.watch`. Do not put a `bool isLoading` on the notifier.

```dart
class RouteBoardModel extends ChangeNotifier {
  RouteBoardModel({required this.day, this.repo = const RouteBoardRepo()});

  final DateTime day;
  final RouteBoardRepo repo;
  var _generation = 0;
  RouteBoardState _state = const RouteBoardLoading();

  RouteBoardState get state => _state;

  Future<void> load() => _fetch(refreshing: false);

  Future<void> refresh() async {
    final current = _state;
    if (current is! RouteBoardReady) return;
    _apply(RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: current.filter,
      refreshing: true,
    ));
    await _fetch(refreshing: true, keep: current);
  }

  void setFilter(RouteFilter filter) {
    final current = _state;
    if (current is! RouteBoardReady) return;
    _apply(RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: filter,
      refreshing: current.refreshing,
    ));
  }

  Future<void> _fetch({required bool refreshing, RouteBoardReady? keep}) async {
    final ticket = ++_generation;
    try {
      final routes = await repo.fetch(day);
      if (ticket != _generation) return;
      _apply(routes.isEmpty
          ? RouteBoardEmpty(day: day)
          : RouteBoardReady(
              day: day,
              routes: routes,
              filter: keep?.filter ?? RouteFilter.open,
            ));
    } catch (error) {
      if (ticket != _generation) return;
      _apply(refreshing && keep != null
          ? keep
          : RouteBoardFailed(day: day, message: 'Could not load routes'));
    }
  }

  void _apply(RouteBoardState next) {
    _state = next;
    notifyListeners();
  }
}

class RouteBoardScreen extends StatelessWidget {
  const RouteBoardScreen({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RouteBoardModel(day: day)..load(),
      child: Consumer<RouteBoardModel>(
        builder: (context, model, _) => RouteBoardView(
          state: model.state,
          onRetry: model.load,
          onRefresh: model.refresh,
          onFilter: model.setFilter,
        ),
      ),
    );
  }
}
```

Provider rules that production code still breaks:

- `notifyListeners()` after a new subtype. Mutating `state.routes.add(...)` and notifying still shows the old shape if the view compares by identity, and it hides illegal combinations. Assign a new object.
- `context.watch` or `Consumer` in `build`. In a callback, `context.read`. `Provider.of` without `listen: false` inside `initState` throws.
- One model per screen. `class AppState extends ChangeNotifier` that owns every screen is the god object.
- Do not also keep the union in a `StatefulWidget`.
- Dispose the model by letting `ChangeNotifierProvider` own it. Do not `new` it in `build`.

## What not to import

Do not add `flutter_riverpod`, `get`, `flutter_bloc`, or `provider` because it is familiar. Match the package the screen already uses. If the project has none, use a `StatefulWidget`. If it has more than one, match the nearest screen and do not mix them on this screen.
