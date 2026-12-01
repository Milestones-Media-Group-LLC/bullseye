import 'package:bullseye_plugin/src/findings.dart';
import 'package:test/test.dart';

void main() {
  test('flag soup is a named warning', () {
    final hits = findingsFor(
      'lib/board.dart',
      'class Model { bool isLoading = true; }\n',
    );
    expect(hits.map((hit) => hit.rule), contains('state.flag_soup'));
    expect(codeFor('state.flag_soup').lowerCaseName, 'state_flag_soup');
    expect(codeFor('state.flag_soup').correctionMessage, isNull);
    expect(
      codeFor('state.flag_soup').problemMessage,
      'Bullseye state.flag_soup. {0}',
    );
  });

  test('a material miss stays quiet until material is imported', () {
    const body =
        'class T { final x = ColorScheme.fromSeed(seedColor: Colors.deepPurple); }\n';
    expect(
      findingsFor('lib/a.dart', body).map((hit) => hit.rule),
      isNot(contains('ux.purple_seed')),
    );
    final imported = findingsFor(
      'lib/a.dart',
      "import 'package:flutter/material.dart';\n$body",
    );
    expect(imported.map((hit) => hit.rule), contains('ux.purple_seed'));
  });

  test('generated files are not a second copy of the scan', () {
    expect(
      findingsFor(
        'lib/board.g.dart',
        'class Model { bool isLoading = true; }\n',
      ),
      isEmpty,
    );
  });
}
