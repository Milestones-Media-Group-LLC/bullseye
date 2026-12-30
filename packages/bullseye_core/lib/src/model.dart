import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/line_info.dart';

import 'strip.dart';

class TypeDecl {
  TypeDecl({
    required this.file,
    required this.name,
    required this.kind,
    required this.modifiers,
    required this.supertype,
    required this.mixins,
    required this.interfaces,
    required this.line,
    required this.endLine,
    required this.methods,
  });

  final String file;
  final String name;
  final String kind;
  final List<String> modifiers;
  String? supertype;
  final List<String> mixins;
  final List<String> interfaces;
  final int line;
  final int endLine;
  final List<String> methods;

  String get id => 't:$file:$name';

  bool get isSealed => modifiers.contains('sealed');
}

class Span {
  const Span(this.startLine, this.endLine);

  final int startLine;
  final int endLine;

  bool contains(int line) => line >= startLine && line <= endLine;
}

class ParsedFile {
  ParsedFile({
    required this.path,
    required this.imports,
    required this.types,
    required this.buildSpans,
    required this.source,
    required this.unit,
    required this.lineInfo,
    this.identifiers = const {},
    this.syntaxErrorCount = 0,
  });

  final String path;
  final List<String> imports;
  final List<TypeDecl> types;
  final List<Span> buildSpans;
  final String source;
  final Set<String> identifiers;
  final int syntaxErrorCount;

  /// The syntax tree of [source]. Unresolved: names are not bound to elements.
  final CompilationUnit unit;
  final LineInfo lineInfo;

  /// Dependency names from the nearest `pubspec.yaml` (dependencies and
  /// dev_dependencies), or null when no package context is known.
  Set<String>? dependencies;

  /// Sealed class names declared across non-test files in the mapped workspace,
  /// or null when scanning a single file in isolation.
  Set<String>? knownSealedTypes;

  /// One-based line of [offset] in [source].
  int lineOf(int offset) => lineInfo.getLocation(offset).lineNumber;

  /// [source] with comments and string contents blanked; rules match code here.
  late final String code = stripDart(source);

  /// [source] with only comments blanked, for rules about user-visible text.
  late final String codeAndStrings = stripDart(source, keepStrings: true);

  int get lines => '\n'.allMatches(source).length + 1;
}

enum Severity { info, warning, error }

enum Confidence { heuristic, syntactic, semantic }

class Hit {
  const Hit({
    required this.group,
    required this.rule,
    required this.file,
    required this.line,
    required this.fix,
    this.severity = Severity.warning,
    this.confidence = Confidence.heuristic,
    this.evidence,
  });

  final String group;
  final String rule;
  final String file;
  final int line;
  final String fix;
  final Severity severity;
  final Confidence confidence;
  final String? evidence;

  Map<String, Object?> toJson() => {
    'group': group,
    'rule': rule,
    'file': file,
    'line': line,
    'fix': fix,
    'severity': severity.name,
    'confidence': confidence.name,
    if (evidence != null) 'evidence': evidence,
  };
}

class Graph {
  Graph({
    required this.nodes,
    required this.edges,
    required this.stack,
    required this.hits,
    required this.files,
    required this.sourceLines,
  });

  final List<Map<String, Object?>> nodes;
  final List<Map<String, Object?>> edges;
  final List<String> stack;
  final List<Hit> hits;
  final int files;
  final int sourceLines;

  Map<String, Object?> toJson() => {
    'schemaVersion': 2,
    'resolution': 'syntax-only',
    'files': files,
    'sourceLines': sourceLines,
    'stack': stack,
    'nodes': nodes,
    'edges': edges,
    'hits': [for (final hit in hits) hit.toJson()],
  };

  static Graph fromJson(Map<String, Object?> json) {
    final hitList = json['hits']! as List;
    final nodeList = json['nodes']! as List;
    final edgeList = json['edges']! as List;
    return Graph(
      nodes: [
        for (final node in nodeList) Map<String, Object?>.from(node as Map),
      ],
      edges: [
        for (final edge in edgeList) Map<String, Object?>.from(edge as Map),
      ],
      stack: [for (final item in json['stack']! as List) item as String],
      hits: [
        for (final raw in hitList)
          Hit(
            group: (raw as Map)['group'] as String,
            rule: raw['rule'] as String,
            file: raw['file'] as String,
            line: raw['line'] as int,
            fix: raw['fix'] as String,
            severity: Severity.values.byName(
              raw['severity'] as String? ?? 'warning',
            ),
            confidence: Confidence.values.byName(
              raw['confidence'] as String? ?? 'heuristic',
            ),
            evidence: raw['evidence'] as String?,
          ),
      ],
      files: json['files']! as int,
      sourceLines: json['sourceLines']! as int,
    );
  }
}
