import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_riverpod/bullseye_riverpod.dart';
import 'package:test/test.dart';

void main() {
  test('riverpod anti-patterns are named, and autoDispose family is not', () {
    final parsed = parseDart('lib/a.dart', '''
final bad = StateProvider<int>((ref) => 0);
final loose = NotifierProvider.family<C, S, int>(C.new);
final held = NotifierProvider.autoDispose.family<C, S, int>(C.new);
class Board extends ConsumerWidget {
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.read(bad);
    return TextButton(onPressed: () { ref.watch(bad); }, child: Text('\$state'));
  }
}
class AppNotifier extends Notifier<int> {}
''');
    final rules = bullseyePlugin.scan(parsed).map((hit) => hit.rule).toSet();
    expect(
      rules,
      containsAll([
        'state.riverpod.state_provider',
        'state.riverpod.family_without_autodispose',
        'state.riverpod.read_in_build',
        'state.riverpod.watch_in_callback',
        'state.riverpod.god_notifier',
      ]),
    );
    expect(
      rules
          .where((rule) => rule == 'state.riverpod.family_without_autodispose')
          .length,
      1,
    );
  });

  test('pubspec detection', () {
    expect(
      bullseyePlugin.stackOf('dependencies:\n  flutter_riverpod: any\n'),
      'riverpod',
    );
    expect(bullseyePlugin.stackOf('dependencies:\n  bloc: any\n'), isNull);
  });

  test('AsyncValue is a second union only beside another union', () {
    List<String> rulesIn(String source) => bullseyePlugin
        .scan(parseDart('lib/a.dart', source))
        .map((hit) => hit.rule)
        .where((rule) => rule == 'state.async_value_and_union')
        .toList();
    expect(
      rulesIn(
        'final items = Provider<AsyncValue<List<Item>>>((ref) => throw 0);',
      ),
      isEmpty,
    );
    expect(
      rulesIn(
        'final board = Provider<AsyncValue<PantryState>>((ref) => throw 0);',
      ),
      hasLength(1),
    );
    expect(
      rulesIn('''
sealed class Mode {}
final items = Provider<AsyncValue<List<Item>>>((ref) => throw 0);
'''),
      hasLength(1),
    );
  });
}
