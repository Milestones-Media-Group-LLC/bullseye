import 'dart:convert';
import 'dart:io';

import 'core_plugin.dart';
import 'model.dart';
import 'package_deps.dart';
import 'parse.dart';
import 'plugin.dart';
import 'policy.dart';
import 'rule_registry.dart';
import 'rules.dart';
import 'workspace_filter.dart';

const outDirName = '.bullseye';

final _commonTypes = {
  'Widget',
  'State',
  'BuildContext',
  'Key',
  'Object',
  'String',
  'int',
  'bool',
  'List',
  'Map',
  'Set',
  'Future',
  'Stream',
  'dynamic',
  'void',
  'override',
  'required',
  'super',
  'Color',
  'Text',
  'EdgeInsets',
};

class ProjectMap {
  ProjectMap({
    required this.graph,
    required this.parsed,
    required this.ownerAdvice,
    Iterable<PolicyDecision<Hit>> policyDecisions = const [],
    Iterable<String> unknownPolicyRuleIds = const [],
  }) : policyDecisions = List.unmodifiable(policyDecisions),
       unknownPolicyRuleIds = List.unmodifiable(unknownPolicyRuleIds);

  final Graph graph;
  final List<ParsedFile> parsed;
  final String ownerAdvice;
  final List<PolicyDecision<Hit>> policyDecisions;
  final List<String> unknownPolicyRuleIds;
}

/// Reuse syntax trees only when the exact source is unchanged. The graph,
/// workspace policy and plugin findings are rebuilt on every request.
class ParseCache {
  final _files = <String, ParsedFile>{};
  int reused = 0;

  ParsedFile parse(String path, String source) {
    final existing = _files[path];
    if (existing != null && existing.source == source) {
      reused++;
      return existing;
    }
    return _files[path] = parseDart(path, source);
  }

  void retain(Set<String> paths) {
    _files.removeWhere((path, _) => !paths.contains(path));
  }
}

ProjectMap mapDirectory(
  Directory root, {
  List<BullseyePlugin> plugins = const [],
  ParseCache? cache,
}) {
  if (cache != null) cache.reused = 0;
  final pubspec = File('${root.path}/pubspec.yaml');
  final pubspecText =
      FileSystemEntity.typeSync(pubspec.path, followLinks: false) ==
          FileSystemEntityType.file
      ? pubspec.readAsStringSync()
      : '';
  final packageName = _pubspecName(pubspecText);
  final active = [
    languagePlugin,
    ...plugins.where((plugin) => plugin.id != languagePlugin.id),
  ];
  final stack = [for (final plugin in active) ?plugin.stackOf(pubspecText)];
  final files = _dartFiles(root, WorkspaceFileFilter.load(root));
  final parsed = <ParsedFile>[];
  var sourceLines = 0;
  for (final file in files) {
    final relative = _relative(root, file);
    final source = file.readAsStringSync();
    sourceLines += '\n'.allMatches(source).length + 1;
    parsed.add(cache?.parse(relative, source) ?? parseDart(relative, source));
  }

  cache?.retain(parsed.map((file) => file.path).toSet());
  // Each file belongs to its nearest pubspec, so a workspace member that
  // depends on provider gets provider rules and its siblings do not.
  final knownSealedTypes = <String>{
    for (final file in parsed)
      if (!file.path.startsWith('test/') &&
          !file.path.startsWith('integration_test/') &&
          !file.path.contains('/test/') &&
          !file.path.contains('/integration_test/'))
        for (final type in file.types)
          if (type.isSealed) type.name,
  };
  final packages = PackageDependencies(stopAt: root.path);
  for (final file in parsed) {
    file.dependencies = packages.forFile('${root.path}/${file.path}');
    file.knownSealedTypes = knownSealedTypes;
  }
  for (final plugin in active) {
    if (plugin.packages.isEmpty || stack.contains(plugin.id)) continue;
    if (parsed.any(
      (file) => file.dependencies?.any(plugin.packages.contains) ?? false,
    )) {
      stack.add(plugin.id);
    }
  }
  final rawHits = <Hit>[
    for (final file in parsed)
      ...dropIgnored(file, [
        for (final plugin in active)
          if (plugin.appliesTo(file)) ...plugin.scan(file),
      ]),
    for (final plugin in active) ...plugin.scanWorkspace(root, parsed),
  ];
  final registry = RuleRegistry.fromPlugins(active);
  final policy = PolicySnapshot.read(
    root,
    paths: [
      for (final file in parsed) file.path,
      for (final hit in rawHits) hit.file,
    ],
  );
  final decisions = [
    for (final hit in rawHits)
      policy.forPath(hit.file).evaluateHit(hit, registry: registry),
  ];
  final hits = projectHits(decisions);
  final byName = <String, List<TypeDecl>>{};
  for (final file in parsed) {
    for (final type in file.types) {
      byName.putIfAbsent(type.name, () => []).add(type);
    }
  }

  final nodes = <Map<String, Object?>>[];
  final edges = <Map<String, Object?>>[];
  final fileIds = {for (final file in parsed) 'f:${file.path}'};

  for (final file in parsed) {
    final fileId = 'f:${file.path}';

    nodes.add({
      'id': fileId,
      'kind': 'file',
      'name': file.path,
      'line': 1,
      'owners': _owners(file, active),
      'syntaxErrorCount': file.syntaxErrorCount,
    });
    for (final type in file.types) {
      nodes.add({
        'id': type.id,
        'kind': type.kind,
        'name': type.name,
        'file': file.path,
        'line': type.line,
        'modifiers': type.modifiers,
        'methods': type.methods.take(12).toList(),
        'owner': _typeOwner(type, [
          for (final plugin in active)
            if (plugin.appliesTo(file)) plugin,
        ]),
      });
      edges.add({'from': fileId, 'to': type.id, 'rel': 'contains'});
      _link(edges, type.id, type.supertype, 'extends');
      for (final mixin in type.mixins) {
        _link(edges, type.id, mixin, 'with');
      }
      for (final interface in type.interfaces) {
        _link(edges, type.id, interface, 'implements');
      }
    }
    for (final import in file.imports) {
      final target = _resolveImport(file.path, import, packageName);
      if (target == null || !fileIds.contains('f:$target')) {
        edges.add({'from': fileId, 'to': 'pkg:$import', 'rel': 'imports'});
      } else {
        edges.add({'from': fileId, 'to': 'f:$target', 'rel': 'imports'});
      }
    }
  }

  // Name-only references are explicitly heuristic. Do not invent edges
  // when several declarations share the same unqualified name.
  for (final file in parsed) {
    for (final name in file.identifiers.toList()..sort()) {
      if (name.length < 4 || _commonTypes.contains(name)) continue;
      final matches = byName[name];
      if (matches == null || matches.length != 1) continue;
      final type = matches.single;
      if (type.file == file.path) continue;
      edges.add({
        'from': 'f:${file.path}',
        'to': type.id,
        'rel': 'ref',
        'confidence': 'heuristic',
      });
    }
  }

  for (final edge in edges) {
    final to = edge['to'];
    if (to is! String || !to.startsWith('name:')) continue;
    final matches = byName[to.substring(5)];
    edge['confidence'] = 'heuristic';
    if (matches != null && matches.length == 1) edge['to'] = matches.first.id;
  }

  return ProjectMap(
    graph: Graph(
      nodes: nodes,
      edges: edges,
      stack: stack,
      hits: hits,
      files: parsed.length,
      sourceLines: sourceLines,
    ),
    parsed: parsed,
    ownerAdvice: _ownerAdvice(stack, active),
    policyDecisions: decisions,
    unknownPolicyRuleIds: policy.unknownRuleIds(registry),
  );
}

String mapSummary(ProjectMap project) {
  final graph = project.graph;
  final types = graph.nodes.where((node) => node['kind'] != 'file').length;
  final stack = graph.stack.isEmpty ? 'none' : graph.stack.join(', ');
  return 'mapped ${graph.files} files, $types types, ${graph.hits.length} slop hits\n'
      'stack: $stack\n'
      'owner: ${project.ownerAdvice}\n'
      'brief: .bullseye/brief.md\n'
      'Do not read the repo. Read the brief, then `bullseye query <Type>`.';
}

void writeMap(Directory root, ProjectMap project) {
  final out = Directory('${root.path}/$outDirName');
  final kind = FileSystemEntity.typeSync(out.path, followLinks: false);
  if (kind != FileSystemEntityType.notFound &&
      kind != FileSystemEntityType.directory) {
    throw const FileSystemException('Unsafe .bullseye output directory');
  }
  out.createSync(recursive: true);
  final outputs = {
    'graph.json': jsonEncode(project.graph.toJson()),
    'brief.md': renderBrief(project),
    'scan.md': renderScan(project.graph.hits),
  };
  for (final name in outputs.keys) {
    final target = '${out.path}/$name';
    final type = FileSystemEntity.typeSync(target, followLinks: false);
    if (type != FileSystemEntityType.notFound &&
        type != FileSystemEntityType.file) {
      throw const FileSystemException('Unsafe Bullseye output file');
    }
  }
  final temp = out.createTempSync('.write-');
  try {
    for (final entry in outputs.entries) {
      File('${temp.path}/${entry.key}')
          .writeAsStringSync(entry.value, flush: true);
    }
    for (final name in outputs.keys) {
      File('${temp.path}/$name').renameSync('${out.path}/$name');
    }
  } finally {
    temp.deleteSync(recursive: true);
  }
}

Graph loadGraph(File file) {
  final json = jsonDecode(file.readAsStringSync());
  if (json is! Map) {
    throw const FormatException('graph.json is not an object');
  }
  return Graph.fromJson(Map<String, Object?>.from(json));
}

String renderBrief(ProjectMap project) {
  final graph = project.graph;
  final briefTokens = (renderScan(graph.hits).length / 4).round();
  final sourceTokens = graph.sourceLines * 12;
  final buffer = StringBuffer()
    ..writeln('# Unslop brief')
    ..writeln()
    ..writeln(
      'Sources: ${graph.files} dart files, ${graph.sourceLines} lines, about $sourceTokens tokens if read whole.',
    )
    ..writeln(
      'Read this brief, then query a name. Do not open a file that is not listed under Read.',
    )
    ..writeln('Resolution: syntax-only; cross-file name matches are heuristic.')
    ..writeln(
      'Stack: ${graph.stack.isEmpty ? 'none detected' : graph.stack.join(', ')}.',
    )
    ..writeln('State owner to use: ${project.ownerAdvice}.')
    ..writeln()
    ..writeln('## Owners')
    ..writeln();

  final owners = [
    for (final node in graph.nodes)
      if (node['kind'] == 'file' && (node['owners']! as List).isNotEmpty)
        '${node['name']} (${(node['owners']! as List).join(', ')})',
  ];
  if (owners.isEmpty) {
    buffer.writeln('No state owner found.');
  } else {
    for (final owner in owners.take(20)) {
      buffer.writeln('- $owner');
    }
  }

  buffer
    ..writeln()
    ..writeln('## Hubs')
    ..writeln();
  final incoming = <String, int>{};
  for (final edge in graph.edges) {
    final to = edge['to']! as String;
    if (!to.startsWith('t:')) continue;
    incoming[to] = (incoming[to] ?? 0) + 1;
  }
  final hubs = incoming.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  if (hubs.isEmpty) {
    buffer.writeln('No cross-file types.');
  } else {
    for (final hub in hubs.take(8)) {
      final node = graph.nodes.cast<Map<String, Object?>>().firstWhere(
        (item) => item['id'] == hub.key,
      );
      buffer.writeln(
        '- ${node['name']} ${node['file']}:${node['line']} (${hub.value} edges)',
      );
    }
  }

  buffer
    ..writeln()
    ..writeln('## Slop')
    ..writeln()
    ..writeln(
      '${graph.hits.length} hits. Fix state first, then logic, then UX.',
    );
  final shown = graph.hits.take(25);
  for (final hit in shown) {
    buffer.writeln('- ${hit.rule} ${hit.file}:${hit.line}');
    buffer.writeln('  ${hit.fix}');
  }
  if (graph.hits.length > 25) {
    buffer.writeln('- ${graph.hits.length - 25} more in .bullseye/scan.md');
  }

  final read = {for (final hit in graph.hits) hit.file};
  buffer
    ..writeln()
    ..writeln('## Read')
    ..writeln();
  if (read.isEmpty) {
    buffer.writeln('No file needs to be opened for slop.');
  } else {
    for (final file in read) {
      final lines =
          graph.hits
              .where((hit) => hit.file == file)
              .map((hit) => hit.line)
              .toList()
            ..sort();
      buffer.writeln('- $file lines ${lines.join(', ')}');
    }
  }
  buffer.writeln();
  buffer.writeln('Query: bullseye query <TypeName>');
  buffer.writeln(
    'About $briefTokens tokens of scan text versus $sourceTokens of source.',
  );
  return buffer.toString();
}

String renderScan(List<Hit> hits) {
  final buffer = StringBuffer()..writeln('# Scan');
  for (final group in ['state', 'logic', 'ux']) {
    final groupHits = hits.where((hit) => hit.group == group).toList();
    buffer.writeln('\n## $group (${groupHits.length})');
    for (final hit in groupHits) {
      buffer.writeln('- ${hit.rule} ${hit.file}:${hit.line} — ${hit.fix}');
    }
  }
  return buffer.toString();
}

String queryGraph(Graph graph, String term) {
  final needle = term.toLowerCase();
  final nodes = graph.nodes
      .where((node) {
        final name = '${node['name'] ?? ''}'.toLowerCase();
        return name.contains(needle);
      })
      .take(12);
  if (nodes.isEmpty) {
    return 'No node matches "$term". Map first, or try a type name from the brief.';
  }
  final buffer = StringBuffer();
  for (final node in nodes) {
    final id = node['id']! as String;
    buffer.writeln(
      '${node['name']} [${node['kind']}] ${node['file'] ?? node['name']}:${node['line']}',
    );
    if (node['modifiers'] case final List<dynamic> mods when mods.isNotEmpty) {
      buffer.writeln('  mods: ${mods.join(' ')}');
    }
    if (node['owner'] case final String owner when owner.isNotEmpty) {
      buffer.writeln('  owner: $owner');
    }
    var shown = 0;
    for (final edge in graph.edges) {
      if (edge['from'] != id && edge['to'] != id) continue;
      if (shown == 16) {
        buffer.writeln('  ... more edges omitted');
        break;
      }
      shown++;
      final rel = edge['rel'];
      final other = edge['from'] == id ? edge['to'] : edge['from'];
      final direction = edge['from'] == id ? '->' : '<-';
      buffer.writeln('  $direction $rel ${_label(graph, other as String)}');
    }
    buffer.writeln();
  }
  return buffer.toString().trimRight();
}

String _label(Graph graph, String id) {
  for (final node in graph.nodes) {
    if (node['id'] == id) {
      final file = node['file'];
      return file == null
          ? '${node['name']}'
          : '${node['name']} ($file:${node['line']})';
    }
  }
  return id;
}

String _ownerAdvice(List<String> stack, List<BullseyePlugin> plugins) {
  if (stack.length > 1) {
    return 'match the nearest screen (${stack.join(', ')}); do not mix on one screen';
  }
  if (stack.isEmpty) {
    return 'StatefulWidget owns the union, StatelessWidget draws the switch';
  }
  for (final plugin in plugins) {
    if (plugin.id == stack.single && plugin.advice.isNotEmpty) {
      return plugin.advice;
    }
  }
  return 'StatefulWidget owns the union, StatelessWidget draws the switch';
}

List<String> _owners(ParsedFile file, List<BullseyePlugin> all) {
  final plugins = [
    for (final plugin in all)
      if (plugin.appliesTo(file)) plugin,
  ];
  final found = <String>{};
  for (final type in file.types) {
    final owner = _typeOwner(type, plugins);
    if (owner != null) found.add(owner);
  }
  for (final plugin in plugins) {
    plugin.annotate(file, found);
  }
  return found.toList();
}

String? _typeOwner(TypeDecl type, List<BullseyePlugin> plugins) {
  for (final plugin in plugins) {
    final owner = plugin.ownerOf(type);
    if (owner != null) return owner;
  }
  return null;
}

void _link(
  List<Map<String, Object?>> edges,
  String from,
  String? name,
  String rel,
) {
  if (name == null || name.isEmpty) return;
  edges.add({'from': from, 'to': 'name:$name', 'rel': rel});
}

String? _resolveImport(String fromFile, String import, String? packageName) {
  if (import.startsWith('dart:')) return null;
  if (import.startsWith('package:')) {
    if (packageName == null || !import.startsWith('package:$packageName/')) {
      return null;
    }
    return 'lib/${import.substring('package:$packageName/'.length)}';
  }
  final fromDir = fromFile.contains('/')
      ? fromFile.substring(0, fromFile.lastIndexOf('/'))
      : '';
  final parts = <String>[
    ...fromDir.split('/')..removeWhere((part) => part.isEmpty),
  ];
  for (final part in import.split('/')) {
    if (part == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else if (part != '.') {
      parts.add(part);
    }
  }
  return parts.join('/');
}

String? _pubspecName(String pubspec) {
  final match = RegExp(r'^name:\s*(\S+)', multiLine: true).firstMatch(pubspec);
  return match?.group(1);
}

/// Discovers workspace Dart sources through the shared [WorkspaceFileFilter]:
/// the built-in skips (`.dart_tool`, `vendor/`, ...), `*.g.dart` (trading off
/// graph/finding visibility into generated code to avoid noise), `.gitignore`,
/// `.bullseyeignore` and `exclude` globs from `bullseye.yaml`.
List<File> _dartFiles(Directory root, WorkspaceFileFilter filter) {
  final files = <File>[];
  void walk(Directory dir) {
    for (final entity in dir.listSync(followLinks: false)) {
      final relative = _relative(root, entity);
      if (entity is Directory) {
        if (filter.excludesDirectory(relative)) continue;
        walk(entity);
      } else if (entity is File && filter.includesFile(relative)) {
        files.add(entity);
      }
    }
  }

  walk(root);
  files.sort((a, b) => a.path.compareTo(b.path));
  return files;
}

String _relative(Directory root, FileSystemEntity file) {
  final rootPath = root.absolute.path.endsWith('/')
      ? root.absolute.path
      : '${root.absolute.path}/';
  final path = file.absolute.path;
  return path.startsWith(rootPath) ? path.substring(rootPath.length) : path;
}
