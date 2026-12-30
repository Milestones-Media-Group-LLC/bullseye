import 'package:bullseye_builder/generate.dart';
import 'package:test/test.dart';

void main() {
  test('a plugin list becomes imports the binary can compile', () {
    final source = generateRegistry('''
plugins:
  - bullseye_riverpod
  - bullseye_bloc
  - bullseye_cupertino
''');
    expect(
      source,
      contains(
        "import 'package:bullseye_riverpod/bullseye_riverpod.dart' as bullseye_riverpod;",
      ),
    );
    expect(
      source,
      contains(
        "import 'package:bullseye_cupertino/bullseye_cupertino.dart'\n"
        '    as bullseye_cupertino;',
      ),
    );
    expect(source, contains('bullseye_bloc.bullseyePlugin'));
    expect(source, contains('const bullseyePlugins = <BullseyePlugin>['));
  });
}
