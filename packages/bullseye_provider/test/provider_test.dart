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
}
