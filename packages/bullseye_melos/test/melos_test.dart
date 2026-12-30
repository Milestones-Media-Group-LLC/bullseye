import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_melos/bullseye_melos.dart';
import 'package:test/test.dart';

void main() {
  test('a pure dart melos member must not import flutter', () {
    final root = Directory.systemTemp.createTempSync('bullseye-melos');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/melos.yaml')
        .writeAsStringSync('name: sample\npackages:\n  - packages/**\n');
    Directory('${root.path}/packages/pure/lib').createSync(recursive: true);
    File('${root.path}/packages/pure/pubspec.yaml')
        .writeAsStringSync('name: pure\nenvironment:\n  sdk: ^3.5.0\n');
    File('${root.path}/packages/pure/lib/widget.dart')
        .writeAsStringSync("import 'package:flutter/widgets.dart';\n");
    final project = mapDirectory(root, plugins: const [bullseyePlugin]);
    expect(
      project.graph.hits.map((hit) => hit.rule),
      contains('melos.flutter_import_in_dart_package'),
    );
  });
}
