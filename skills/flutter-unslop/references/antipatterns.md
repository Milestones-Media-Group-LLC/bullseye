# Anti-patterns

Each pair is a shape the harness already flags. Copy the fix, not a new architecture.

## state.flag_soup

```dart
class BoardState {
  bool isLoading = true;
  bool hasError = false;
  List<Stop>? stops;
}
```

```dart
sealed class BoardState {}
final class BoardLoading extends BoardState {}
final class BoardFailed extends BoardState {
  BoardFailed(this.message);
  final String message;
}
final class BoardReady extends BoardState {
  BoardReady(this.stops);
  final List<Stop> stops;
}
```

## state.obs_field

```dart
final loading = true.obs;
final stops = <Stop>[].obs;
final error = RxnString();
```

```dart
BoardState state = const BoardLoading();
void apply(BoardState next) {
  state = next;
  update();
}
```

## state.controller_in_build

```dart
Widget build(BuildContext context) {
  final search = TextEditingController();
  return TextField(controller: search);
}
```

```dart
class _BoardState extends State<BoardScreen> {
  late final TextEditingController _search;
  @override
  void initState() {
    super.initState();
    _search = TextEditingController();
  }
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}
```

The screen mode still does not live in this `State` if a notifier or `GetxController` already owns it.

## logic.await_setstate_without_mounted

```dart
Future<void> load() async {
  final stops = await repo.fetch();
  setState(() => _state = BoardReady(stops));
}
```

```dart
Future<void> load() async {
  final ticket = ++_generation;
  final stops = await repo.fetch();
  if (!mounted || ticket != _generation) return;
  setState(() => _state = BoardReady(stops));
}
```

## ux.shrink_wrap

```dart
Column(
  children: [
    ListView(shrinkWrap: true, children: rows),
  ],
)
```

```dart
Column(
  children: [
    Expanded(child: ListView.builder(itemCount: rows.length, itemBuilder: row)),
  ],
)
```

## ux.fullscreen_spinner

```dart
if (isLoading) return const Center(child: CircularProgressIndicator());
return ListView(children: rows);
```

```dart
return BoardReadyView(stops: stops, refreshing: refreshing);
```

Refresh sets `refreshing` on the ready subtype. The list stays.

## ux.exception_string

```dart
Text(error.toString())
```

```dart
Text('Routes did not load')
TextButton(onPressed: onRetry, child: const Text('Retry'))
```

## ux.purple_seed and ux.greeting

```dart
ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple))
Text('Welcome back 👋')
```

```dart
ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: accentFromTheWorld))
Text('Tuesday routes')
```

The accent is used once. The title is the page or the period.
