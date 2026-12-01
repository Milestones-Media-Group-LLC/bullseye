import 'dart:convert';
import 'dart:io';

import 'package:bullseye/bullseye.dart';

const serverName = 'Bullseye';
const serverVersion = '0.1.0';

const instructions = 'Bullseye is the target. Call bullseye_map before you read a Flutter repo. '
    'Read the brief it returns. Call bullseye_query for one type before opening a second file. '
    'Call bullseye_analyze and bullseye_test instead of pasting analyzer or test logs. '
    'One state owner per screen: StatefulWidget, Riverpod, GetX, BLoC, or Provider. Do not mix them.';

/// Speaks MCP over one JSON object per line. Returns the response line, or
/// null when the request is a notification.
String? handleMessage(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;
  Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    return _error(null, -32700, 'Parse error');
  }
  if (decoded is! Map) return _error(null, -32600, 'Invalid request');
  final request = Map<String, Object?>.from(decoded);
  final id = request['id'];
  final method = request['method'];
  if (method is! String) return id == null ? null : _error(id, -32600, 'Invalid request');
  if (id == null) return null;

  final params = request['params'];
  final map = params is Map ? Map<String, Object?>.from(params) : <String, Object?>{};
  switch (method) {
    case 'initialize':
      final version = map['protocolVersion'];
      return _result(id, {
        'protocolVersion': version is String && version.isNotEmpty ? version : '2024-11-05',
        'capabilities': {
          'tools': {'listChanged': false},
        },
        'serverInfo': {'name': serverName, 'version': serverVersion},
        'instructions': instructions,
      });
    case 'ping':
      return _result(id, <String, Object?>{});
    case 'tools/list':
      return _result(id, {'tools': _tools});
    case 'tools/call':
      final name = map['name'];
      final arguments = map['arguments'];
      final args = arguments is Map ? Map<String, Object?>.from(arguments) : <String, Object?>{};
      if (name is! String) return _error(id, -32602, 'Tool name is required');
      final text = _call(name, args);
      return _result(id, {
        'content': [
          {'type': 'text', 'text': text.text},
        ],
        'isError': text.isError,
      });
    default:
      return _error(id, -32601, 'Method not found');
  }
}

void serve(Stream<String> input, IOSink output) {
  input.listen((line) {
    final response = handleMessage(line);
    if (response != null) {
      output.writeln(response);
    }
  });
}

final _tools = [
  _tool(
    'bullseye_map',
    'Map a Flutter project. Returns a short brief and writes .bullseye/. Read the brief. Do not read the repo first.',
    {'root': _string('Project root containing pubspec.yaml')},
    ['root'],
  ),
  _tool(
    'bullseye_query',
    'Show one type and the edges into it. Call this before opening a second file.',
    {
      'root': _string('Project root that has already been mapped, or any root to map on the fly'),
      'name': _string('Type name, or part of one'),
    },
    ['root', 'name'],
  ),
  _tool(
    'bullseye_analyze',
    'Collapse dart analyze --format=machine or flutter analyze --machine. Pass log or path, not both raw console output.',
    {
      'log': _string('Machine-format analyzer text'),
      'path': _string('File containing that text'),
    },
    [],
  ),
  _tool(
    'bullseye_test',
    'Collapse dart test --reporter json or flutter test --reporter json down to the failing tests.',
    {
      'log': _string('JSON reporter text'),
      'path': _string('File containing that text'),
    },
    [],
  ),
];

Map<String, Object?> _tool(
  String name,
  String description,
  Map<String, Object?> properties,
  List<String> required,
) {
  return {
    'name': name,
    'description': description,
    'inputSchema': {
      'type': 'object',
      'properties': properties,
      'required': required,
    },
  };
}

Map<String, Object?> _string(String description) => {
      'type': 'string',
      'description': description,
    };

class _Text {
  const _Text(this.text, {this.isError = false});

  final String text;
  final bool isError;
}

_Text _call(String name, Map<String, Object?> args) {
  switch (name) {
    case 'bullseye_map':
      final root = args['root'];
      if (root is! String || root.isEmpty) return const _Text('root is required', isError: true);
      final dir = Directory(root);
      if (!dir.existsSync()) return _Text('No such directory: $root', isError: true);
      final project = mapDirectory(dir, plugins: bullseyePlugins);
      writeMap(dir, project);
      return _Text('${mapSummary(project)}\n\n${renderBrief(project)}');
    case 'bullseye_query':
      final root = args['root'];
      final typeName = args['name'];
      if (root is! String || typeName is! String || typeName.isEmpty) {
        return const _Text('root and name are required', isError: true);
      }
      final dir = Directory(root);
      if (!dir.existsSync()) return _Text('No such directory: $root', isError: true);
      final graphFile = File('$root/.bullseye/graph.json');
      final graph = graphFile.existsSync() ? loadGraph(graphFile) : mapDirectory(dir, plugins: bullseyePlugins).graph;
      return _Text(queryGraph(graph, typeName));
    case 'bullseye_analyze':
      return _Text(summarizeAnalyze(_readLog(args)));
    case 'bullseye_test':
      return _Text(summarizeTests(_readLog(args)));
    default:
      return _Text('Unknown tool: $name', isError: true);
  }
}

String _readLog(Map<String, Object?> args) {
  final log = args['log'];
  if (log is String && log.isNotEmpty) return log;
  final path = args['path'];
  if (path is String && path.isNotEmpty) {
    final file = File(path);
    if (!file.existsSync()) return '';
    return file.readAsStringSync();
  }
  return '';
}

String _result(Object? id, Map<String, Object?> result) {
  return jsonEncode({'jsonrpc': '2.0', 'id': id, 'result': result});
}

String _error(Object? id, int code, String message) {
  return jsonEncode({
    'jsonrpc': '2.0',
    'id': id,
    'error': {'code': code, 'message': message},
  });
}
