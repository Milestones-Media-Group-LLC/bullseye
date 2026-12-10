import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  test('strings and comments do not become types', () {
    final parsed = parseDart('sample.dart', '''
class Real extends Parent {}
const hidden = "class Fake extends Parent {}";
// class Comment extends Parent {}
''');
    expect(parsed.types.map((type) => type.name), ['Real']);
    expect(parsed.types.single.supertype, 'Parent');
  });

  test('a doc comment does not hide class modifiers', () {
    final parsed = parseDart('lib/state.dart', '''
/// Every screen a person can see.
sealed class PantryState {}
''');
    expect(parsed.types.single.isSealed, isTrue);
  });

  test('language rules catch flag soup without a state package', () {
    final parsed = parseDart('lib/a.dart', 'class Model { bool isLoading = true; }\n');
    final rules = languagePlugin.scan(parsed).map((hit) => hit.rule);
    expect(rules, contains('state.flag_soup'));
  });

  test('line rules match code, not comments or string contents', () {
    final parsed = parseDart('lib/a.dart', r'''
// print('commented out');
/* outer /* nested */ print('still a comment'); */
/// Call print(x) to debug.
const a = 'print(x)';
const b = r'print(x) \';
const c = """
print('multi-line string')
""";
void f(Object e) {
  final d = 'value: ${print(e)}';
  print(d);
}
''');
    final lines = languagePlugin.scan(parsed)
        .where((hit) => hit.rule == 'logic.print')
        .map((hit) => hit.line);
    expect(lines, [10, 11]);
  });

  test('analyze log collapses to codes', () {
    const raw = '''
ERROR|COMPILE_TIME_ERROR|UNDEFINED_GETTER|/app/lib/a.dart|10|2|3|The getter x is not defined
INFO|LINT|PREFER_CONST_CONSTRUCTORS|/app/lib/b.dart|3|1|8|Use const
''';
    expect(summarizeAnalyze(raw), contains('UNDEFINED_GETTER'));
    expect(summarizeAnalyze(''), 'analyze: no issues.');
  });

  test('test log keeps failures only', () {
    const raw = '''
{"type":"testStart","test":{"id":1,"name":"ok"}}
{"type":"testDone","testID":1,"result":"success"}
{"type":"testStart","test":{"id":2,"name":"bad"}}
{"type":"error","testID":2,"error":"Expected: a","stackTrace":"#0 t (test/a_test.dart:4:1)"}
{"type":"testDone","testID":2,"result":"failure"}
''';
    final summary = summarizeTests(raw);
    expect(summary, contains('bad'));
    expect(summary, isNot(contains('\nok')));
  });

  test('flag soup includes private and inferred flags', () {
    final parsed = parseDart('lib/a.dart', '''
class _FormState {
  bool _isSaving = false;
  var _isLoading = true;
  late bool hasError;
  bool loaded = false;
}
''');
    final lines = languagePlugin.scan(parsed)
        .where((hit) => hit.rule == 'state.flag_soup')
        .map((hit) => hit.line);
    expect(lines, [2, 3, 4]);
  });

  test('a fake delay is a hard-coded wait, with or without type arguments', () {
    final parsed = parseDart('lib/a.dart', '''
Future<void> a() => Future.delayed(const Duration(seconds: 2));
Future<void> b() => Future<void>.delayed(Duration(milliseconds: 800));
Future<List<int>> c() => Future<List<int>>.delayed(const Duration(seconds: 1), () => []);
Future<void> yieldTurn() => Future<void>.delayed(Duration.zero);
Future<void> zero() => Future.delayed(const Duration(seconds: 0));
Future<void> wait(Duration backoff) => Future<void>.delayed(backoff);
''');
    final hits = languagePlugin.scan(parsed).where((hit) => hit.rule == 'logic.fake_delay');
    expect(hits.map((hit) => hit.line), [1, 2, 3]);
    expect(hits.every((hit) => hit.confidence == Confidence.syntactic), isTrue);
  });

  test('logic.empty_catch flags only a catch with no statements', () {
    final parsed = parseDart('lib/a.dart', '''
void a() {
  try { run(); } catch (_) {}
  try { run(); } catch (e) {
    // comment only
  }
  try { run(); } catch (_) { rethrow; }
  try { run(); } catch (error, stack) { report(error, stack); }
}
''');
    final lines = languagePlugin.scan(parsed)
        .where((hit) => hit.rule == 'logic.empty_catch')
        .map((hit) => hit.line);
    expect(lines, [2, 3]);
  });

  test('the map drops hits the analyzer plugin would ignore, and only those', () {
    final root = Directory.systemTemp.createTempSync('bullseye-ignore');
    addTearDown(() => root.deleteSync(recursive: true));
    Directory('${root.path}/lib').createSync();
    File('${root.path}/lib/a.dart').writeAsStringSync(r'''
void f() {
  // ignore: bullseye_plugin/logic_print
  print('above');
  print('trailing'); // ignore: bullseye_plugin/logic_print
  // ignore: bullseye/logic_print
  print('wrong prefix');
  print('// ignore: bullseye_plugin/logic_print');
  print('plain');
}
''');
    File('${root.path}/lib/b.dart').writeAsStringSync('''
// ignore_for_file: bullseye_plugin/logic_print
void g() => print('anywhere');
''');
    final hits = mapDirectory(root).graph.hits.where((hit) => hit.rule == 'logic.print');
    expect(hits.map((hit) => '${hit.file}:${hit.line}'), ['lib/a.dart:6', 'lib/a.dart:7', 'lib/a.dart:8']);
  });

  test('logic.empty_catch and logic.fake_delay skip test paths and require word boundaries', () {
    const source = '''
Future<void> poll() async {
  try {
    await Future<void>.delayed(const Duration(seconds: 1));
  } catch (_) {}
}
''';
    expect(
      languagePlugin.scan(parseDart('lib/service.dart', source)).map((h) => h.rule).toSet(),
      {'logic.empty_catch', 'logic.fake_delay'},
    );
    for (final testPath in [
      'test/service_test.dart',
      'integration_test/flow_test.dart',
      'apps/rivet_app/test/service_test.dart',
      'apps/rivet_app/integration_test/flow_test.dart',
    ]) {
      expect(
        languagePlugin.scan(parseDart(testPath, source)).map((h) => h.rule),
        isEmpty,
        reason: testPath,
      );
    }
    final nonCatch = parseDart('lib/helper.dart', 'void uncatch(int _) {}\n');
    expect(
      languagePlugin.scan(nonCatch).map((h) => h.rule),
      isNot(contains('logic.empty_catch')),
    );
  });
}
