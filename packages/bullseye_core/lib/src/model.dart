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
  });

  final String path;
  final List<String> imports;
  final List<TypeDecl> types;
  final List<Span> buildSpans;
  final String source;

  int get lines => '\n'.allMatches(source).length + 1;
}

class Hit {
  const Hit({
    required this.group,
    required this.rule,
    required this.file,
    required this.line,
    required this.fix,
  });

  final String group;
  final String rule;
  final String file;
  final int line;
  final String fix;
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
        'files': files,
        'sourceLines': sourceLines,
        'stack': stack,
        'nodes': nodes,
        'edges': edges,
        'hits': [
          for (final hit in hits)
            {
              'group': hit.group,
              'rule': hit.rule,
              'file': hit.file,
              'line': hit.line,
              'fix': hit.fix,
            },
        ],
      };

  static Graph fromJson(Map<String, Object?> json) {
    final hitList = json['hits']! as List;
    final nodeList = json['nodes']! as List;
    final edgeList = json['edges']! as List;
    return Graph(
      nodes: [for (final node in nodeList) Map<String, Object?>.from(node as Map)],
      edges: [for (final edge in edgeList) Map<String, Object?>.from(edge as Map)],
      stack: [for (final item in json['stack']! as List) item as String],
      hits: [
        for (final raw in hitList)
          Hit(
            group: (raw as Map)['group'] as String,
            rule: raw['rule'] as String,
            file: raw['file'] as String,
            line: raw['line'] as int,
            fix: raw['fix'] as String,
          ),
      ],
      files: json['files']! as int,
      sourceLines: json['sourceLines']! as int,
    );
  }
}
