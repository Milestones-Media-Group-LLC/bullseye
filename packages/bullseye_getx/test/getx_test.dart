import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_getx/bullseye_getx.dart';
import 'package:test/test.dart';

void main() {
  test('obs and Get.context are getx misses', () {
    final parsed = parseDart('lib/a.dart', '''
class C extends GetxController {
  final loading = false.obs;
  void show() => Get.context!;
}
''');
    final rules = bullseyePlugin.scan(parsed).map((hit) => hit.rule);
    expect(rules, containsAll(['state.obs_field', 'state.getx.context']));
    expect(bullseyePlugin.ownerOf(parsed.types.single), 'getx');
  });
}
