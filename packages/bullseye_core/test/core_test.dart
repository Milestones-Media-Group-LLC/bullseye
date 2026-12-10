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
}
