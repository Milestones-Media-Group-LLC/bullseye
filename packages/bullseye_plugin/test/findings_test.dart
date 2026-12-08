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
      expect(hidden.state, NativePolicyState.applied);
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

  test('invalid policy names the reason and the next read recovers', () {
    final root = Directory.systemTemp.createTempSync('bullseye-native-bad-');
    try {
      Directory('${root.path}/lib').createSync();
      const source = 'class Model { bool isLoading = true; }\n';
      File('${root.path}/bullseye.json').writeAsStringSync('{"extra":true}');
      final broken = nativeReport(
        '${root.path}/lib/board.dart',
        source,
        root: root,
        relativePath: 'lib/board.dart',
      );
      expect(broken.state, NativePolicyState.invalid);
      expect(broken.policyError, 'Invalid Bullseye policy');
      expect(broken.findings.map((hit) => hit.rule), contains('state.flag_soup'));

      File('${root.path}/bullseye.json').writeAsStringSync(
        '{"disabledRules":["state.flag_soup"]}',
      );
      final recovered = nativeReport(
        '${root.path}/lib/board.dart',
        source,
        root: root,
        relativePath: 'lib/board.dart',
      );
      expect(recovered.state, NativePolicyState.applied);
      expect(recovered.policyError, isNull);
      expect(
        recovered.findings.map((hit) => hit.rule),
        isNot(contains('state.flag_soup')),
      );
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('missing and outside roots are unavailable and do not read a parent', () {
    const source = 'class Model { bool isLoading = true; }\n';
    final missing = nativeReport('/tmp/board.dart', source);
    expect(missing.state, NativePolicyState.unavailable);
    expect(missing.findings.map((hit) => hit.rule), contains('state.flag_soup'));

    final root = Directory.systemTemp.createTempSync('bullseye-native-out-');
    try {
      File('${root.path}/bullseye.json').writeAsStringSync(
        '{"disabledRules":["state.flag_soup"]}',
      );
      final outside = nativeReport(
        '/tmp/board.dart',
        source,
        root: root,
        relativePath: null,
      );
      expect(outside.state, NativePolicyState.unavailable);
      expect(outside.findings.map((hit) => hit.rule), contains('state.flag_soup'));
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('workspace policy matches the CLI and a package root does not invent it', () {
    final root = Directory.systemTemp.createTempSync('bullseye-native-ws-');
    try {
      final package = Directory('${root.path}/packages/a/lib')
        ..createSync(recursive: true);
      const source = 'class Model { bool isLoading = true; }\n';
      File('${package.path}/board.dart').writeAsStringSync(source);
      File('${root.path}/bullseye.json').writeAsStringSync(
        '{"disabledRules":["state.flag_soup"],"severity":{"logic.print":"error"}}',
      );
      final cli = mapDirectory(root).graph.hits.where(
        (hit) => hit.rule == 'state.flag_soup',
      );
      expect(cli, isEmpty);

      final fromWorkspace = nativeReport(
        '${package.path}/board.dart',
        source,
        root: root,
        relativePath: 'packages/a/lib/board.dart',
      );
      expect(fromWorkspace.state, NativePolicyState.applied);
      expect(
        fromWorkspace.findings.map((hit) => hit.rule),
        isNot(contains('state.flag_soup')),
      );

      final fromPackage = nativeReport(
        '${package.path}/board.dart',
        source,
        root: Directory('${root.path}/packages/a'),
        relativePath: 'lib/board.dart',
      );
      expect(
        fromPackage.findings.map((hit) => hit.rule),
        contains('state.flag_soup'),
      );
      expect(
        selectPolicyRoot(
          packageRoot: '${root.path}/packages/a',
          analyzerWorkspaceRoot: root.path,
        ),
        root.path,
      );
      expect(
        selectPolicyRoot(
          packageRoot: '${root.path}/packages/a',
          analyzerWorkspaceRoot: '/other',
        ),
        '${root.path}/packages/a',
      );
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('linked policy files and directories are not followed', () {
    final parent = Directory.systemTemp.createTempSync('bullseye-native-link-');
    try {
      const source = 'class Model { bool isLoading = true; }\n';
      final real = Directory('${parent.path}/real')..createSync();
      Directory('${real.path}/lib').createSync();
      Link('${real.path}/bullseye.json').createSync('${real.path}/bullseye.json');
      final linkedFile = nativeReport(
        '${real.path}/lib/board.dart',
        source,
        root: real,
        relativePath: 'lib/board.dart',
      );
      expect(linkedFile.state, NativePolicyState.invalid);
      expect(linkedFile.policyError, 'bullseye.json must be a regular file');
      expect(
        linkedFile.findings.map((hit) => hit.rule),
        contains('state.flag_soup'),
      );

      final outside = Directory('${parent.path}/outside')..createSync();
      Link('${outside.path}/bullseye.json').createSync(
        '${outside.path}/bullseye.json',
      );
      final nested = Directory('${parent.path}/nested')..createSync();
      Directory('${nested.path}/lib').createSync();
      Link('${nested.path}/lib/gone').createSync(outside.path);
      final linkedDir = nativeReport(
        '${nested.path}/lib/gone/board.dart',
        source,
        root: nested,
        relativePath: 'lib/gone/board.dart',
      );
      expect(linkedDir.state, NativePolicyState.invalid);
      expect(linkedDir.policyError, 'Unsafe or missing policy directory');
      expect(
        linkedDir.findings.map((hit) => hit.rule),
        contains('state.flag_soup'),
      );

      final viaLink = Link('${parent.path}/root-link')..createSync(real.path);
      final linkedRoot = nativeReport(
        '${real.path}/lib/board.dart',
        source,
        root: Directory(viaLink.path),
        relativePath: 'lib/board.dart',
      );
      expect(linkedRoot.state, NativePolicyState.invalid);
      expect(linkedRoot.policyError, 'Policy root must be a real directory');
      expect(
        linkedRoot.findings.map((hit) => hit.rule),
        contains('state.flag_soup'),
      );
    } finally {
      parent.deleteSync(recursive: true);
    }
  });

  test('relativeToRoot stays inside the package', () {
    expect(relativeToRoot('/pkg', '/pkg/lib/a.dart'), 'lib/a.dart');
    expect(relativeToRoot('/pkg', '/other/lib/a.dart'), isNull);
  });

  test('plugin and workspace scan select the same files', () {
    final root = Directory.systemTemp.createTempSync('bullseye-parity-');
    try {
      const source = 'void f() { print(1); }\n';
      final files = [
        'lib/a.dart', 'lib/a.g.dart', 'gen/b.dart', 'examples/c.dart',
        'vendor/d.dart', 'lib/legacy_old.dart', 'lib/legacy_keep.dart',
        '.dart_tool/e.dart', 'tool/f.dart',
      ];
      for (final f in files) {
        File('${root.path}/$f')
          ..createSync(recursive: true)
          ..writeAsStringSync(source);
      }
      File('${root.path}/pubspec.yaml').writeAsStringSync('name: demo\n');
      File('${root.path}/.gitignore').writeAsStringSync('gen/\n');
      File('${root.path}/.bullseyeignore').writeAsStringSync('examples/\n');
      File('${root.path}/bullseye.yaml').writeAsStringSync(
        'exclude:\n  - "**/legacy_*.dart"\n  - "!lib/legacy_keep.dart"\n',
      );
      final scanned = mapDirectory(root, plugins: bullseyePlugins)
          .graph
          .nodes
          .where((n) => n['kind'] == 'file')
          .map((n) => n['name'] as String)
          .toSet();
      final viaPlugin = {
        for (final f in files)
          if (nativeReport('${root.path}/$f', source,
                  root: root, relativePath: f)
              .findings
              .isNotEmpty)
            f,
      };
      expect(viaPlugin, scanned);
      expect(scanned, {'lib/a.dart', 'lib/legacy_keep.dart', 'tool/f.dart'});
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('unreadable ignore file keeps findings and reports why', () {
    final root = Directory.systemTemp.createTempSync('bullseye-badignore-');
    try {
      Directory('${root.path}/lib').createSync();
      File('${root.path}/.bullseyeignore').writeAsStringSync('../escape\n');
      final report = nativeReport(
        '${root.path}/lib/a.dart',
        'void f() { print(1); }\n',
        root: root,
        relativePath: 'lib/a.dart',
      );
      expect(report.state, NativePolicyState.invalid);
      expect(report.policyError, contains('.bullseyeignore'));
      expect(report.findings, isNotEmpty);
    } finally {
      root.deleteSync(recursive: true);
    }
  });
}
