import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:bullseye_cli/bullseye_cli.dart';

void main() {
  test(
    'state-tool rules run only in workspace members that depend on the tool',
    () {
      final root = Directory.systemTemp.createTempSync('bullseye-scope');
      addTearDown(() => root.deleteSync(recursive: true));
      void write(String path, String text) => (File(
        '${root.path}/$path',
      )..createSync(recursive: true)).writeAsStringSync(text);
      write('pubspec.yaml', 'name: ws\nworkspace:\n  - shop\n  - core\n');
      write(
        'shop/pubspec.yaml',
        'name: shop\ndependencies:\n  provider: ^6.0.0\n',
      );
      write('core/pubspec.yaml', 'name: core\ndependencies:\n  meta: ^1.0.0\n');
      const notifier = '''
class Cart extends ChangeNotifier {
  final items = <String>[];
  void add(String item) { items.add(item); notifyListeners(); }
}
''';
      write('shop/lib/cart.dart', notifier);
      write('core/lib/cart.dart', notifier);

      final project = mapDirectory(root, plugins: bullseyePlugins);
      final mutations = project.graph.hits
          .where((hit) => hit.rule == 'state.provider.mutate')
          .map((hit) => hit.file);
      expect(mutations, ['shop/lib/cart.dart']);
      expect(project.graph.stack, ['provider']);
      final owners = {
        for (final node in project.graph.nodes)
          if (node['kind'] == 'file') node['name']: node['owners'],
      };
      expect(owners['shop/lib/cart.dart'], contains('provider'));
      expect(owners['core/lib/cart.dart'], isNot(contains('provider')));
    },
  );

  test('strings and comments do not become types', () {
    final parsed = parseDart('sample.dart', '''
class Real extends Parent {}
const hidden = "class Fake extends Parent {}";
// class Comment extends Parent {}
''');
    expect(parsed.types.map((type) => type.name), ['Real']);
    expect(parsed.types.single.supertype, 'Parent');
  });

  test('slop fixture hits the state, logic, and ux rules', () {
    final source = File('fixtures/slop_screen.dart').readAsStringSync();
    final parsed = parseDart('fixtures/slop_screen.dart', source);
    final rules = scanRules(parsed);
    expect(
      rules,
      containsAll([
        'state.flag_soup',
        'state.future_builder',
        'state.obs_field',
        'state.controller_in_build',
        'state.get_put_in_build',
        'logic.empty_catch',
        'logic.print',
        'logic.fake_delay',
        'logic.await_setstate_without_mounted',
        'ux.purple_seed',
        'ux.screenutil',
        'ux.shrink_wrap',
        'ux.greeting',
        'ux.exception_string',
        'ux.fullscreen_spinner',
        'ux.heavy_type',
        'ux.glass',
        'ux.media_query_size',
        'ux.emoji_icon',
      ]),
    );
    expect(
      parsed.types.map((type) => type.name),
      containsAll(['SlopScreen', 'SlopController']),
    );
    final screen = parsed.types.firstWhere((type) => type.name == 'SlopScreen');
    expect(screen.supertype, 'StatelessWidget');
    expect(screen.methods, contains('build'));
  });

  test('sealed view is not flag soup', () {
    final source = File('fixtures/sealed_screen.dart').readAsStringSync();
    final parsed = parseDart('fixtures/sealed_screen.dart', source);
    final rules = scanRules(parsed);
    expect(rules, isNot(contains('state.flag_soup')));
    expect(rules, isNot(contains('state.future_builder')));
    expect(rules, isNot(contains('state.controller_in_build')));
    final state = parsed.types.firstWhere(
      (type) => type.name == 'RouteBoardState',
    );
    expect(state.modifiers, contains('sealed'));
    final ready = parsed.types.firstWhere(
      (type) => type.name == 'RouteBoardReady',
    );
    expect(ready.supertype, 'RouteBoardState');
  });

  test('map query and brief stay small', () {
    final root = Directory.systemTemp.createTempSync('unslop-map');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/pubspec.yaml').writeAsStringSync(
      'name: sample\ndependencies:\n  flutter_riverpod: any\n',
    );
    Directory('${root.path}/lib').createSync();
    File(
      '${root.path}/lib/board.dart',
    ).writeAsStringSync(File('fixtures/sealed_screen.dart').readAsStringSync());
    File(
      '${root.path}/lib/slop.dart',
    ).writeAsStringSync(File('fixtures/slop_screen.dart').readAsStringSync());

    final lines = <String>[];
    expect(runCli(['map', root.path], write: lines.add), 0);
    expect(lines.join('\n'), contains('slop hits'));
    expect(
      File('${root.path}/.bullseye/brief.md').readAsStringSync(),
      contains('## Read'),
    );

    lines.clear();
    expect(
      runCli(['query', 'RouteBoardReady', root.path], write: lines.add),
      0,
    );
    final query = lines.join('\n');
    expect(query, contains('RouteBoardReady'));
    expect(query, contains('extends'));
    expect(query, contains('RouteBoardState'));

    final brief = File('${root.path}/.bullseye/brief.md').readAsStringSync();
    expect(brief, contains('lib/slop.dart'));
    expect(brief, isNot(contains('class SlopScreen')));
    expect(brief.length, lessThan(8000));
  });

  test('bloc and provider are distinct owners', () {
    final root = Directory.systemTemp.createTempSync('bullseye-owners');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/pubspec.yaml').writeAsStringSync('''
name: sample
dependencies:
  flutter_bloc: any
  provider: any
''');
    Directory('${root.path}/lib').createSync();
    for (final name in [
      'bloc_screen.dart',
      'provider_screen.dart',
      'bloc_slop.dart',
    ]) {
      File('${root.path}/lib/$name')
          .writeAsStringSync(File('fixtures/$name').readAsStringSync());
    }
    final project = mapDirectory(root, plugins: bullseyePlugins);
    expect(project.graph.stack, containsAll(['bloc', 'provider']));
    expect(mapSummary(project), contains('do not mix'));
    final rules = project.graph.hits.map((hit) => hit.rule).toSet();
    expect(
      rules,
      containsAll([
        'state.legacy_bloc',
        'state.bloc_stale_emit',
        'state.app_god',
        'state.flag_soup',
      ]),
    );
    final bloc = project.graph.nodes.firstWhere(
      (node) => node['name'] == 'RouteBoardBloc',
    );
    final model = project.graph.nodes.firstWhere(
      (node) => node['name'] == 'RouteBoardModel',
    );
    expect(bloc['owner'], 'bloc');
    expect(model['owner'], 'provider');
  });

  test('analyze log collapses to codes', () {
    const raw = '''
ERROR|COMPILE_TIME_ERROR|UNDEFINED_GETTER|/app/lib/a.dart|10|2|3|The getter x is not defined
INFO|LINT|PREFER_CONST_CONSTRUCTORS|/app/lib/b.dart|3|1|8|Use const
INFO|LINT|PREFER_CONST_CONSTRUCTORS|/app/lib/b.dart|9|1|8|Use const
INFO|LINT|PREFER_CONST_CONSTRUCTORS|/app/lib/c.dart|1|1|4|Use const
INFO|LINT|PREFER_CONST_CONSTRUCTORS|/app/lib/d.dart|1|1|4|Use const
''';
    final summary = summarizeAnalyze(raw);
    expect(summary, contains('UNDEFINED_GETTER'));
    expect(summary, contains('PREFER_CONST_CONSTRUCTORS ×4'));
    expect(summary, contains('1 more'));
    expect(summary.split('\n').length, lessThan(12));
  });

  test('analyze and test summarize stdin text', () {
    const machine =
        'WARNING|STATIC_WARNING|STATE_FLAG_SOUP|board.dart|2|3|22|Bullseye state.flag_soup\n';
    final analyze = <String>[];
    expect(runCli(['analyze', '-'], stdinText: machine, write: analyze.add), 0);
    expect(analyze.single, contains('STATE_FLAG_SOUP'));
    final omitted = <String>[];
    expect(runCli(['analyze'], stdinText: machine, write: omitted.add), 0);
    expect(omitted.single, contains('STATE_FLAG_SOUP'));

    const tests = '''
{"type":"testStart","test":{"id":1,"name":"failed arm shows retry"}}
{"type":"testDone","testID":1,"result":"failure","hidden":false}
''';
    final testOut = <String>[];
    expect(runCli(['test', '-'], stdinText: tests, write: testOut.add), 0);
    expect(testOut.single, contains('failed arm shows retry'));
  });

  test('the analyze entrypoint reads stdin', () async {
    final process = await Process.start(Platform.resolvedExecutable, [
      'run',
      'bin/bullseye.dart',
      'analyze',
      '-',
    ], workingDirectory: _bullseyePackage().path);
    process.stdin.write(
      'WARNING|STATIC_WARNING|STATE_FLAG_SOUP|board.dart|2|3|22|Bullseye state.flag_soup\n',
    );
    await process.stdin.close();
    final out = await process.stdout.transform(utf8.decoder).join();
    expect(await process.exitCode, 0);
    expect(out, contains('STATE_FLAG_SOUP'));
    expect(out, isNot(contains('no issues')));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('test log keeps failures only', () {
    const raw = '''
{"type":"testStart","test":{"id":1,"name":"loading arm"}}
{"type":"testDone","testID":1,"result":"success","hidden":false}
{"type":"testStart","test":{"id":2,"name":"failed arm shows retry"}}
{"type":"error","testID":2,"error":"Expected: Retry\\nActual: Submit","stackTrace":"#0 main.<fn> (test/board_test.dart:12:5)\\n#1 more"}
{"type":"testDone","testID":2,"result":"failure","hidden":false}
''';
    final summary = summarizeTests(raw);
    expect(summary, contains('1 passed, 1 failed'));
    expect(summary, contains('failed arm shows retry'));
    expect(summary, contains('test/board_test.dart:12:5'));
    expect(summary, isNot(contains('loading arm')));
  });

  test('findings --files prints scanned workspace paths', () {
    final root = Directory.systemTemp.createTempSync('bullseye-files-flag');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/lib/a.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('class A {}\n');
    File('${root.path}/lib/b.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('class B {}\n');
    File('${root.path}/.bullseyeignore').writeAsStringSync('lib/b.dart\n');
    final lines = <String>[];
    expect(runCli(['findings', '--files', root.path], write: lines.add), 0);
    expect(lines, ['lib/a.dart']);
  });
}

Directory _bullseyePackage() {
  final here = Directory.current;
  if (File('${here.path}/bin/bullseye.dart').existsSync()) return here;
  final nested = Directory('${here.path}/packages/bullseye_cli');
  if (File('${nested.path}/bin/bullseye.dart').existsSync()) return nested;
  throw StateError('bullseye package not found from ${here.path}');
}

Set<String> scanRules(ParsedFile file) {
  final project = mapDirectory(_single(file), plugins: bullseyePlugins);
  return project.graph.hits.map((hit) => hit.rule).toSet();
}

Directory _single(ParsedFile file) {
  final root = Directory.systemTemp.createTempSync('unslop-one');
  addTearDown(() => root.deleteSync(recursive: true));
  final out = File('${root.path}/${file.path}');
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(file.source);
  return root;
}
