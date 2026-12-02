import 'dart:io';

import 'package:analyzer/error/error.dart' show DiagnosticSeverity;
import 'package:bullseye/bullseye.dart';
import 'package:bullseye_plugin/src/findings.dart';
import 'package:bullseye_plugin/src/rule.dart';
import 'package:test/test.dart';

void main() {
  test('flag soup is a named warning', () {
    final hits = findingsFor(
      'lib/board.dart',
      'class Model { bool isLoading = true; }\n',
    );
    expect(hits.map((hit) => hit.rule), contains('state.flag_soup'));
    expect(codeFor('state.flag_soup')!.lowerCaseName, 'state_flag_soup');
    expect(codeFor('state.flag_soup')!.correctionMessage, isNull);
    expect(
      codeFor('state.flag_soup')!.problemMessage,
      'Bullseye state.flag_soup. {0}',
    );
    expect(codeFor('state.flag_soup')!.severity, DiagnosticSeverity.WARNING);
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

  test('native codes are the file catalog and unknown ids are not bullseye', () {
    final fileIds = bullseyeRuleRegistry
        .forScope(RuleScope.file)
        .map((rule) => rule.id)
        .toSet();
    expect(bullseyeCodes.map((code) => code.lowerCaseName), [
      for (final rule in bullseyeRuleRegistry.forScope(RuleScope.file))
        rule.diagnosticName,
    ]);
    expect(
      bullseyeCodes.map((code) => code.lowerCaseName),
      isNot(contains('bullseye')),
    );
    expect(
      bullseyeCodes.map((code) => code.lowerCaseName),
      isNot(contains('melos_flutter_import_in_dart_package')),
    );
    expect(fileIds, isNot(contains('melos.flutter_import_in_dart_package')));
    expect(codeFor('not.a.rule'), isNull);
    expect(codeFor('melos.flutter_import_in_dart_package'), isNull);
  });

  test('disabledRules suppresses and a later file is reread', () {
    final root = Directory.systemTemp.createTempSync('bullseye-native-');
    try {
      final lib = Directory('${root.path}/lib')..createSync();
      File('${root.path}/bullseye.json').writeAsStringSync(
        '{"disabledRules":["state.flag_soup"],"severity":{"logic.print":"error"}}',
      );
      const source = 'class Model { bool isLoading = true; }\nprint(1);\n';
      final hidden = nativeReport(
        '${lib.path}/board.dart',
        source,
        root: root,
        relativePath: 'lib/board.dart',
      );
      expect(hidden.policyError, isNull);
      expect(hidden.findings.map((hit) => hit.rule), isNot(contains('state.flag_soup')));
      expect(hidden.findings.map((hit) => hit.rule), contains('logic.print'));
      expect(codeFor('logic.print')!.severity, DiagnosticSeverity.WARNING);

      File('${root.path}/bullseye.json').writeAsStringSync('{"disabledRules":["logic.print"]}');
      final reloaded = nativeReport(
        '${lib.path}/board.dart',
        source,
        root: root,
        relativePath: 'lib/board.dart',
      );
      expect(reloaded.findings.map((hit) => hit.rule), contains('state.flag_soup'));
      expect(reloaded.findings.map((hit) => hit.rule), isNot(contains('logic.print')));
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('invalid policy is reported and the catalog findings stay', () {
    final root = Directory.systemTemp.createTempSync('bullseye-native-bad-');
    try {
      File('${root.path}/bullseye.json').writeAsStringSync('{"extra":true}');
      final report = nativeReport(
        '${root.path}/lib/board.dart',
        'class Model { bool isLoading = true; }\n',
        root: root,
        relativePath: 'lib/board.dart',
      );
      expect(report.policyError, isNotNull);
      expect(report.findings.map((hit) => hit.rule), contains('state.flag_soup'));
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('relativeToRoot stays inside the package', () {
    expect(relativeToRoot('/pkg', '/pkg/lib/a.dart'), 'lib/a.dart');
    expect(relativeToRoot('/pkg', '/other/lib/a.dart'), isNull);
  });
}
