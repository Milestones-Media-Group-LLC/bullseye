import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('bullseye-filter-'));
  tearDown(() => root.deleteSync(recursive: true));

  void write(String rel, String text) {
    final f = File('${root.path}/$rel')..createSync(recursive: true);
    f.writeAsStringSync(text);
  }

  WorkspaceFileFilter load() => WorkspaceFileFilter.load(root);

  test('floor: skipped dirs, non-dart and generated files', () {
    final f = load();
    expect(f.includesFile('lib/a.dart'), isTrue);
    expect(f.includesFile('lib/a.g.dart'), isFalse);
    expect(f.includesFile('lib/a.txt'), isFalse);
    for (final d in ['.dart_tool', 'build', '.git', 'node_modules', 'vendor']) {
      expect(f.includesFile('$d/x.dart'), isFalse, reason: d);
      expect(f.includesFile('lib/$d/x.dart'), isFalse, reason: d);
      expect(f.excludesDirectory(d), isTrue, reason: d);
    }
  });

  test('floor cannot be re-included by negation', () {
    write('.bullseyeignore', '!vendor/\n!*.g.dart\n');
    final f = load();
    expect(f.includesFile('vendor/x.dart'), isFalse);
    expect(f.includesFile('lib/a.g.dart'), isFalse);
  });

  test('honors .gitignore by default', () {
    write('.gitignore', '.cache/\n');
    expect(load().includesFile('.cache/bullseye/demo/main.dart'), isFalse);
    expect(load().includesFile('lib/a.dart'), isTrue);
  });

  test('useGitignore: false opts out', () {
    write('.gitignore', 'lib/\n');
    write('bullseye.yaml', 'useGitignore: false\n');
    expect(load().includesFile('lib/a.dart'), isTrue);
  });

  test('.bullseyeignore and exclude globs, with layered negation', () {
    write('.gitignore', 'gen/\n');
    write('.bullseyeignore', 'examples/\n');
    write(
      'bullseye.yaml',
      'exclude:\n  - "**/legacy_*.dart"\n  - "!lib/legacy_keep.dart"\n',
    );
    final f = load();
    expect(f.includesFile('examples/a.dart'), isFalse);
    expect(f.includesFile('lib/legacy_old.dart'), isFalse);
    expect(f.includesFile('lib/legacy_keep.dart'), isTrue);
    expect(f.includesFile('gen/a.dart'), isFalse);
    expect(f.excludesDirectory('examples'), isTrue);
  });

  test('json fallback works; both files is an error', () {
    write('bullseye.json', '{"exclude":["tool/"]}');
    expect(load().includesFile('tool/a.dart'), isFalse);
    write('bullseye.yaml', 'exclude: []\n');
    expect(() => load(), throwsA(isA<FormatException>()));
  });

  test('invalid config values fail closed', () {
    write('bullseye.yaml', 'exclude: nope\n');
    expect(() => load(), throwsA(isA<FormatException>()));
    write('bullseye.yaml', 'useGitignore: maybe\n');
    expect(() => load(), throwsA(isA<FormatException>()));
    write('bullseye.yaml', 'exclude:\n  - "../outside"\n');
    expect(() => load(), throwsA(isA<IgnoreFormatException>()));
    write('bullseye.yaml', 'surprise: true\n');
    expect(() => RulePolicy.read(root), throwsA(isA<FormatException>()));
    write('bullseye.yaml', ': : :\n  - [');
    expect(() => load(), throwsA(isA<FormatException>()));
  });

  test('exclude/useGitignore only valid in the root config', () {
    write('bullseye.yaml', 'exclude: []\n');
    write('lib/bullseye.yaml', 'exclude:\n  - x\n');
    expect(
      () => PolicySnapshot.read(root, paths: ['lib/a.dart']),
      throwsA(isA<FormatException>()),
    );
  });

  test('yaml policy keys match json behavior', () {
    write(
      'bullseye.yaml',
      'disabledRules:\n  - logic.print\nseverity:\n  state.flag_soup: error\n',
    );
    final policy = RulePolicy.read(root);
    expect(policy.disabled, {'logic.print'});
    expect(policy.severity['state.flag_soup'], Severity.error);
  });

  test('linked or oversize ignore files are rejected', () {
    write('real_ignore', 'x\n');
    Link('${root.path}/.bullseyeignore').createSync('${root.path}/real_ignore');
    expect(() => load(), throwsA(isA<FormatException>()));
    Link('${root.path}/.bullseyeignore').deleteSync();
    write('.bullseyeignore', '#' * (maxIgnoreFileBytes + 1));
    expect(() => load(), throwsA(isA<FormatException>()));
  });

  test('non-directory root is refused', () {
    write('file', 'x');
    expect(
      () => WorkspaceFileFilter.load(Directory('${root.path}/file')),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('mapDirectory honors the filter', () {
    write('pubspec.yaml', 'name: demo\n');
    write('lib/a.dart', 'class A {}\n');
    write('.cache/dep/lib/b.dart', 'class B {}\n');
    write('.gitignore', '.cache/\n');
    final names = mapDirectory(root).graph.nodes
        .where((n) => n['kind'] == 'file')
        .map((n) => n['name'])
        .toSet();
    expect(names, {'lib/a.dart'});
  });
}
