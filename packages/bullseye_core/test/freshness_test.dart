import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'AST handles indented declarations, prefixed types and expression builds',
    () {
      final file = parseDart('lib/a.dart', '''
  class Thing extends prefix.Parent<int> {
    Widget build(BuildContext context) => Text('GhostType');
  }
  // class GhostType {}
''');
      expect(file.types.single.name, 'Thing');
      expect(file.types.single.supertype, 'Parent');
      expect(file.buildSpans, hasLength(1));
      expect(file.identifiers, isNot(contains('GhostType')));
    },
  );

  test('cache observes edits, additions, deletions and policy changes', () {
    final root = Directory.systemTemp.createTempSync('bullseye-fresh');
    addTearDown(() => root.deleteSync(recursive: true));
    final a = File('${root.path}/a.dart')..writeAsStringSync('class Alpha {}');
    final b = File('${root.path}/b.dart')..writeAsStringSync('class Bravo {}');
    final cache = ParseCache();
    mapDirectory(root, cache: cache);
    mapDirectory(root, cache: cache);
    expect(cache.reused, 2);
    a.writeAsStringSync('class Changed { bool isLoading = true; }');
    b.deleteSync();
    final c = File('${root.path}/c.dart')
      ..writeAsStringSync('class Charlie {}');
    final graph = mapDirectory(root, cache: cache).graph;
    expect(cache.reused, 0);
    expect(
      graph.nodes.map((n) => n['name']),
      containsAll(['Changed', 'Charlie']),
    );
    expect(graph.nodes.map((n) => n['name']), isNot(contains('Bravo')));
    expect(graph.hits.single.toJson()['confidence'], 'syntactic');
    File('${root.path}/bullseye.json')
        .writeAsStringSync('{"severity":{"state.flag_soup":"error"}}');
    final changed = mapDirectory(root, cache: cache).graph;
    expect(cache.reused, 2);
    expect(changed.hits.single.severity, Severity.error);
    expect(
      Graph.fromJson(changed.toJson()).hits.single.severity,
      Severity.error,
    );
    File('${root.path}/bullseye.json')
        .writeAsStringSync('{"disabledRules":["state.flag_soup"]}');
    expect(mapDirectory(root, cache: cache).graph.hits, isEmpty);
    c.deleteSync();
  });

  test('comment and duplicate names do not create reference edges', () {
    final root = Directory.systemTemp.createTempSync('bullseye-refs');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/a.dart')
        .writeAsStringSync('class Alpha {} class Bravo {}');
    File('${root.path}/b.dart').writeAsStringSync('class Bravo {}');
    File('${root.path}/c.dart')
        .writeAsStringSync('// Alpha\nclass Charlie { Bravo? value; }');
    final graph = mapDirectory(root).graph;
    expect(graph.edges.where((e) => e['rel'] == 'ref'), isEmpty);
  });

  test(
    'mapDirectory skips vendor/ and *.g.dart files while scanning lib/*.dart',
    () {
      final root = Directory.systemTemp.createTempSync('bullseye-skip');
      addTearDown(() => root.deleteSync(recursive: true));
      Directory('${root.path}/lib').createSync(recursive: true);
      Directory('${root.path}/vendor/pkg/lib').createSync(recursive: true);
      File('${root.path}/lib/app.dart').writeAsStringSync('class AppModel {}');
      File('${root.path}/lib/app.g.dart')
          .writeAsStringSync('class GeneratedModel { bool isLoading = true; }');
      File('${root.path}/vendor/pkg/lib/vendored.dart')
          .writeAsStringSync('class VendoredModel { bool isLoading = true; }');
      final project = mapDirectory(root);
      expect(project.parsed.map((f) => f.path), ['lib/app.dart']);
      expect(
        project.graph.nodes
            .where((n) => n['kind'] != 'file')
            .map((n) => n['name']),
        ['AppModel'],
      );
      expect(project.graph.hits, isEmpty);
    },
  );
}
