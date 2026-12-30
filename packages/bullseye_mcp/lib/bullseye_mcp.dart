/// Model Context Protocol (MCP) server exposing Bullseye over stdio.
library;

import 'dart:convert';
import 'dart:io';

import 'package:bullseye_cli/bullseye_cli.dart';

/// Name reported by the server in MCP `initialize` responses.
const serverName = 'Bullseye';

/// Version reported by the server in MCP `initialize` responses.
const serverVersion = '0.1.0';

/// Default guidance returned to MCP clients during initialization.
const instructions =
    'Register both servers. The official one is `dart mcp-server`. '
    'Use it for the language: analyze_files, fixes, format, symbols, pub, pub.dev, tests, and a running app. '
    'Give analyze_files absolute file: URIs in paths, or no paths; it reports no errors for relative paths. '
    'When the bullseye analyzer plugin is enabled, those diagnostics already include Bullseye warnings. Do not scan the same files again for the same hits. '
    'Use Bullseye for the screen. Call bullseye_map before you read a Flutter repo. Read the brief. '
    'Call bullseye_query before opening a second file. The brief names the one state owner. Do not ask the Dart server which package owns the screen, and do not add a second one. '
    'bullseye_analyze and bullseye_test only collapse a machine log or a JSON reporter you already have. If the Dart server already returned a short result, do not paste it here. '
    'melos.flutter_import_in_dart_package is a workspace finding from bullseye_map, not an analyzer diagnostic.';

/// Local stdio trust boundary for workspace and log file access.
///
/// Allowed [roots] are configured by the launcher rather than by tool
/// arguments, and every candidate path is canonicalized before checking
/// containment.
class WorkspaceAccess {
  /// Creates a trust boundary authorizing access beneath [roots].
  ///
  /// Each root is canonicalized by resolving symbolic links.
  WorkspaceAccess(Iterable<Directory> roots)
    : roots = roots
          .map((root) => root.resolveSymbolicLinksSync())
          .toList(growable: false);

  /// Canonicalized absolute paths of authorized workspace roots.
  final List<String> roots;
  final _caches = <String, ParseCache>{};

  bool _contains(String root, String path) {
    final prefix = root.endsWith(Platform.pathSeparator)
        ? root
        : '$root${Platform.pathSeparator}';
    return path == root || path.startsWith(prefix);
  }

  /// Resolves [path] to a canonical [Directory] within [roots].
  ///
  /// Throws a [FormatException] if [path] resolves outside every allowed root.
  Directory directory(String path) {
    final canonical = Directory(path).resolveSymbolicLinksSync();
    if (!roots.any((root) => _contains(root, canonical))) {
      throw const FormatException('Workspace root is not authorized');
    }
    return Directory(canonical);
  }

  /// Resolves [path] to a canonical [File] within [roots].
  ///
  /// Throws a [FormatException] if [path] resolves outside every allowed root.
  File file(String path) {
    final canonical = File(path).resolveSymbolicLinksSync();
    if (!roots.any((root) => _contains(root, canonical))) {
      throw const FormatException('Log path is not authorized');
    }
    return File(canonical);
  }

  /// Maps [root] with the bundled Bullseye plugins, reusing a bounded cache.
  ProjectMap map(Directory root) {
    // Bound retention across multiple subdirectories.
    if (!_caches.containsKey(root.path) && _caches.length >= 8) {
      _caches.remove(_caches.keys.first);
    }
    return mapDirectory(
      root,
      plugins: bullseyePlugins,
      cache: _caches.putIfAbsent(root.path, ParseCache.new),
    );
  }
}

final _defaultAccess = WorkspaceAccess([Directory.current]);

/// Handles a single newline-delimited JSON-RPC MCP message.
///
/// Returns the serialized JSON response line, or `null` when [line] is empty
/// or represents a notification. Uses [access] to authorize filesystem paths,
/// defaulting to the current working directory.
String? handleMessage(String line, {WorkspaceAccess? access}) {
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
  if (method is! String) {
    return id == null ? null : _error(id, -32600, 'Invalid request');
  }
  if (id == null) return null;

  final params = request['params'];
  final map = params is Map
      ? Map<String, Object?>.from(params)
      : <String, Object?>{};
  switch (method) {
    case 'initialize':
      final version = map['protocolVersion'];
      return _result(id, {
        'protocolVersion': version is String && version.isNotEmpty
            ? version
            : '2024-11-05',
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
      final args = arguments is Map
          ? Map<String, Object?>.from(arguments)
          : <String, Object?>{};
      if (name is! String) return _error(id, -32602, 'Tool name is required');
      _Text text;
      try {
        text = _call(name, args, access ?? _defaultAccess);
      } on FormatException {
        text = const _Text(
          'Invalid arguments, policy or unauthorized path',
          isError: true,
        );
      } on FileSystemException {
        text = const _Text(
          'Workspace or log is unavailable or unsafe',
          isError: true,
        );
      }
      return _result(id, {
        'content': [
          {'type': 'text', 'text': text.text},
        ],
        if (text.structured != null) 'structuredContent': text.structured,
        'isError': text.isError,
      });
    default:
      return _error(id, -32601, 'Method not found');
  }
}

/// Listens to newline-delimited MCP requests on [input] and writes responses
/// to [output].
///
/// Uses [access] to enforce allowed workspace and log roots when handling tool
/// calls.
void serve(Stream<String> input, IOSink output, {WorkspaceAccess? access}) {
  input.listen((line) {
    final response = handleMessage(line, access: access);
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
      'root': _string(
        'Project root that has already been mapped, or any root to map on the fly',
      ),
      'name': _string('Type name, or part of one'),
    },
    ['root', 'name'],
  ),
  _tool(
    'bullseye_findings',
    'Return versioned JSON graph and findings, including evidence and confidence.',
    {'root': _string('Authorized project root')},
    ['root'],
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
  const _Text(this.text, {this.isError = false, this.structured});

  final String text;
  final bool isError;
  final Map<String, Object?>? structured;
}

_Text _call(String name, Map<String, Object?> args, WorkspaceAccess access) {
  switch (name) {
    case 'bullseye_map':
      final root = args['root'];
      if (root is! String || root.isEmpty) {
        return const _Text('root is required', isError: true);
      }
      final dir = access.directory(root);
      final project = access.map(dir);
      writeMap(dir, project);
      return _Text('${mapSummary(project)}\n\n${renderBrief(project)}');
    case 'bullseye_query':
      final root = args['root'];
      final typeName = args['name'];
      if (root is! String || typeName is! String || typeName.isEmpty) {
        return const _Text('root and name are required', isError: true);
      }
      final dir = access.directory(root);
      return _Text(queryGraph(access.map(dir).graph, typeName));
    case 'bullseye_findings':
      final root = args['root'];
      if (root is! String || root.isEmpty) {
        return const _Text('root is required', isError: true);
      }
      final data = access.map(access.directory(root)).graph.toJson();
      return _Text(jsonEncode(data), structured: data);
    case 'bullseye_analyze':
      return _Text(summarizeAnalyze(_readLog(args, access)));
    case 'bullseye_test':
      return _Text(summarizeTests(_readLog(args, access)));
    default:
      return _Text('Unknown tool: $name', isError: true);
  }
}

String _readLog(Map<String, Object?> args, WorkspaceAccess access) {
  final log = args['log'];
  final path = args['path'];
  if (log is String && path == null) return log;
  if (path is String && path.isNotEmpty && log == null) {
    return access.file(path).readAsStringSync();
  }
  throw const FormatException('Pass exactly one log or path');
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
