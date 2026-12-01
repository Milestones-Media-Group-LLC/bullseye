import 'package:bullseye_flutter/bullseye_flutter.dart';
import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  test('a controller constructed in build is a flutter rule', () {
    final parsed = parseDart('lib/a.dart', '''
class Page extends StatelessWidget {
  Widget build(BuildContext context) {
    final c = TextEditingController();
    return Text(c.text);
  }
}
''');
    expect(bullseyePlugin.scan(parsed).map((hit) => hit.rule), contains('state.controller_in_build'));
    expect(bullseyePlugin.ownerOf(parsed.types.single), 'stateless');
  });
}
