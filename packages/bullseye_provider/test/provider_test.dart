import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_provider/bullseye_provider.dart';
import 'package:test/test.dart';

void main() {
  test('a god ChangeNotifier that mutates its list', () {
    final parsed = parseDart('lib/a.dart', '''
class AppState extends ChangeNotifier {
  final items = <String>[];
  void add(String item) { items.add(item); notifyListeners(); }
}
''');
    final rules = bullseyePlugin.scan(parsed).map((hit) => hit.rule).toSet();
    expect(rules, containsAll(['state.app_god', 'state.provider.mutate']));
    expect(bullseyePlugin.ownerOf(parsed.types.single), 'provider');
  });

  test(
    'state.provider.mutate flags a field mutated in place, not one replaced',
    () {
      final parsed = parseDart('lib/cart.dart', '''
class Cart extends ChangeNotifier {
  List<String> items = [];
  final _log = <String>[];
  void add(String item) {
    items.add(item);
    notifyListeners();
  }
  void replace(String item) {
    final next = [...items]..add(item);
    items = next;
    notifyListeners();
  }
  void trace(String line) => _log.add(line);
}
''');
      final lines = bullseyePlugin
          .scan(parsed)
          .where((hit) => hit.rule == 'state.provider.mutate')
          .map((hit) => hit.line);
      expect(lines, [5]);
    },
  );
}
