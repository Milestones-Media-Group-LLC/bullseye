import 'package:bullseye_builder/generate.dart';
import 'package:test/test.dart';

void main() {
  test('a plugin list becomes imports the binary can compile', () {
    final source = generateRegistry('''
plugins:
  - bullseye_riverpod
  - bullseye_bloc
''');
    expect(source, contains("import 'package:bullseye_riverpod/bullseye_riverpod.dart' as bullseye_riverpod;"));
    expect(source, contains('bullseye_bloc.bullseyePlugin'));
    expect(source, contains('const bullseyePlugins = <BullseyePlugin>['));
  });
}
