import 'dart:convert';
import 'dart:io';

import 'package:bullseye_mcp/bullseye_mcp.dart';
import 'package:test/test.dart';

void main() {
  test('initialize and tools/list name the suite', () {
    final init = jsonDecode(
      handleMessage('''
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{}}}
''')!,
    );
    expect(init['result']['serverInfo']['name'], 'Bullseye');
    expect(init['result']['instructions'], contains('bullseye_map'));

    final listed = jsonDecode(
      handleMessage('{"jsonrpc":"2.0","id":2,"method":"tools/list"}')!,
    );
    final names = [
      for (final tool in listed['result']['tools'] as List)
        (tool as Map)['name'],
    ];
    expect(names, [
      'bullseye_map',
      'bullseye_query',
      'bullseye_findings',
      'bullseye_analyze',
      'bullseye_test',
    ]);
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
    File(
      '${root.path}/pubspec.yaml',
    ).writeAsStringSync('name: sample\ndependencies:\n  flutter_bloc: any\n');
    Directory('${root.path}/lib').createSync();
    File('${root.path}/lib/board.dart').writeAsStringSync(
      'class RouteBoardBloc extends Bloc<Object, Object> {}\n',
    );

    final raw = handleMessage(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': 3,
        'method': 'tools/call',
        'params': {
          'name': 'bullseye_map',
          'arguments': {'root': root.path},
        },
      }),
      access: WorkspaceAccess([root]),
    )!;
    final body = jsonDecode(raw) as Map;
    final text = ((body['result'] as Map)['content'] as List).first as Map;
    expect(text['text'], contains('stack: bloc'));
    expect(text['text'], contains('Bloc or Cubit'));
    expect(text['text'], isNot(contains('class RouteBoardBloc')));
    expect(File('${root.path}/.bullseye/graph.json').existsSync(), isTrue);
  });

  test('MCP rejects sibling paths and observes changes after map', () {
    final parent = Directory.systemTemp.createTempSync('bullseye-access');
    addTearDown(() => parent.deleteSync(recursive: true));
    final root = Directory('${parent.path}/workspace')..createSync();
    final sibling = Directory('${parent.path}/workspace-other')..createSync();
    final outside = File('${sibling.path}/outside.log')
      ..writeAsStringSync('private');
    final source = File('${root.path}/a.dart')
      ..writeAsStringSync('class Original {}');
    final access = WorkspaceAccess([root]);
    Map<String, dynamic> call(String name, Map<String, dynamic> args) =>
        (jsonDecode(
              handleMessage(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': 1,
                  'method': 'tools/call',
                  'params': {'name': name, 'arguments': args},
                }),
                access: access,
              )!,
            ) as Map<String, dynamic>)['result']
            as Map<String, dynamic>;
    expect(call('bullseye_map', {'root': sibling.path})['isError'], true);
    expect(call('bullseye_analyze', {'path': outside.path})['isError'], true);
    expect(call('bullseye_analyze', {})['isError'], true);
    expect(call('bullseye_map', {'root': root.path})['isError'], false);
    source.writeAsStringSync('class Updated {}');
    expect(
      call('bullseye_query', {
        'root': root.path,
        'name': 'Updated',
      })['content'].toString(),
      contains('Updated [class]'),
    );
    expect(
      call('bullseye_findings', {
        'root': root.path,
      })['structuredContent']['schemaVersion'],
      2,
    );
    if (!Platform.isWindows) {
      final link = Link('${root.path}/escape')..createSync(sibling.path);
      expect(call('bullseye_map', {'root': link.path})['isError'], true);
      Directory('${root.path}/.bullseye').deleteSync(recursive: true);
      Link('${root.path}/.bullseye').createSync(sibling.path);
      expect(call('bullseye_map', {'root': root.path})['isError'], true);
      expect(File('${sibling.path}/graph.json').existsSync(), false);
    }
  });
}
