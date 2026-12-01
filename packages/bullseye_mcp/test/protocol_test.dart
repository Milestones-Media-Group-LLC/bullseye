import 'dart:convert';
import 'dart:io';

import 'package:bullseye_mcp/bullseye_mcp.dart';
import 'package:test/test.dart';

void main() {
  test('initialize and tools/list name the suite', () {
    final init = jsonDecode(handleMessage('''
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{}}}
''')!);
    expect(init['result']['serverInfo']['name'], 'Bullseye');
    expect(init['result']['instructions'], contains('bullseye_map'));

    final listed = jsonDecode(handleMessage('{"jsonrpc":"2.0","id":2,"method":"tools/list"}')!);
    final names = [
      for (final tool in listed['result']['tools'] as List) (tool as Map)['name'],
    ];
    expect(names, ['bullseye_map', 'bullseye_query', 'bullseye_analyze', 'bullseye_test']);
  });

  test('a notification gets no response', () {
    expect(
      handleMessage('{"jsonrpc":"2.0","method":"notifications/initialized"}'),
      isNull,
    );
  });

  test('bullseye_map returns a brief instead of source', () {
    final root = Directory.systemTemp.createTempSync('bullseye-mcp');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/pubspec.yaml').writeAsStringSync('name: sample\ndependencies:\n  flutter_bloc: any\n');
    Directory('${root.path}/lib').createSync();
    File('${root.path}/lib/board.dart').writeAsStringSync('class RouteBoardBloc extends Bloc<Object, Object> {}\n');

    final raw = handleMessage(jsonEncode({
      'jsonrpc': '2.0',
      'id': 3,
      'method': 'tools/call',
      'params': {
        'name': 'bullseye_map',
        'arguments': {'root': root.path},
      },
    }))!;
    final body = jsonDecode(raw) as Map;
    final text = ((body['result'] as Map)['content'] as List).first as Map;
    expect(text['text'], contains('stack: bloc'));
    expect(text['text'], contains('Bloc or Cubit'));
    expect(text['text'], isNot(contains('class RouteBoardBloc')));
    expect(File('${root.path}/.bullseye/graph.json').existsSync(), isTrue);
  });
}
