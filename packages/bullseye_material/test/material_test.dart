import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_material/bullseye_material.dart';
import 'package:test/test.dart';

void main() {
  test('purple seed is material, and only when material is imported', () {
    const body = 'Widget build() => Container(color: Colors.deepPurple);';
    final withKit = parseDart(
      'lib/a.dart',
      "import 'package:flutter/material.dart';\n$body",
    );
    final without = parseDart('lib/b.dart', body);
    expect(
      bullseyePlugin.scan(withKit).map((hit) => hit.rule),
      contains('ux.purple_seed'),
    );
    expect(bullseyePlugin.scan(without), isEmpty);
  });

  test('package:material_ui is material too', () {
    final parsed = parseDart('lib/main.dart', '''
import 'package:material_ui/material_ui.dart';
final theme = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple));
''');
    expect(
      bullseyePlugin.scan(parsed).map((hit) => hit.rule),
      contains('ux.purple_seed'),
    );
  });

  test(
    'only a centered spinner on a screen without an app bar replaces the page',
    () {
      List<int> spinners(String source) => bullseyePlugin
          .scan(
            parseDart(
              'lib/a.dart',
              "import 'package:material_ui/material_ui.dart';\n$source",
            ),
          )
          .where((hit) => hit.rule == 'ux.fullscreen_spinner')
          .map((hit) => hit.line)
          .toList();
      expect(
        spinners('''
final page = Scaffold(
  body: Center(
    child: CircularProgressIndicator(),
  ),
);
'''),
        [4],
      );
      expect(
        spinners('''
final page = Scaffold(
  appBar: AppBar(title: Text('Pantry')),
  body: Center(child: CircularProgressIndicator()),
);
'''),
        isEmpty,
      );
      expect(
        spinners('''
final save = FilledButton(onPressed: null, child: CircularProgressIndicator());
'''),
        isEmpty,
      );
    },
  );
}
