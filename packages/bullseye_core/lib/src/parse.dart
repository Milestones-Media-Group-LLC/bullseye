import 'strip.dart';
import 'model.dart';

final _decl = RegExp(
  r'(?:^|\n)[ \t]*((?:(?:sealed|base|final|interface|abstract|mixin)[ \t]+)*)(class|enum|mixin)[ \t]+(\w+)',
);

final _extension = RegExp(
  r'(?:^|\n)[ \t]*extension[ \t]+(\w+)[ \t]+on[ \t]+(\w+)',
);

final _import = RegExp(
  r'''(?:^|\n)[ \t]*(?:import|export)[ \t]+['"]([^'"]+)['"]''',
);

ParsedFile parseDart(String path, String source) {
  final stripped = stripDart(source);
  final imports = [for (final match in _import.allMatches(source)) match.group(1)!];
  final types = <TypeDecl>[];
  final builds = <Span>[];

  for (final match in _decl.allMatches(stripped)) {
    final headerStart = match.end;
    final brace = stripped.indexOf('{', headerStart);
    if (brace < 0) continue;
    final header = stripped.substring(headerStart, brace);
    final mods = (match.group(1) ?? '')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final decl = TypeDecl(
      file: path,
      name: match.group(3)!,
      kind: match.group(2)!,
      modifiers: mods,
      supertype: _firstType(header, 'extends'),
      mixins: _typeList(header, 'with'),
      interfaces: _typeList(header, 'implements'),
      line: lineOf(source, match.start),
      methods: _methods(stripped, brace),
    );
    types.add(decl);
  }

  for (final match in _extension.allMatches(stripped)) {
    types.add(
      TypeDecl(
        file: path,
        name: match.group(1)!,
        kind: 'extension',
        modifiers: const [],
        supertype: match.group(2),
        mixins: const [],
        interfaces: const [],
        line: lineOf(source, match.start),
        methods: const [],
      ),
    );
  }

  builds.addAll(_buildSpans(stripped));
  return ParsedFile(
    path: path,
    imports: imports,
    types: types,
    buildSpans: builds,
    source: source,
  );
}

String? _firstType(String header, String keyword) {
  final match = RegExp('$keyword\\s+(\\w+)').firstMatch(header);
  return match?.group(1);
}

List<String> _typeList(String header, String keyword) {
  final match = RegExp('$keyword\\s+([^{]+)').firstMatch(header);
  if (match == null) return const [];
  return [
    for (final part in match.group(1)!.split(','))
      if (RegExp(r'(\w+)').firstMatch(part.trim()) case final found?) found.group(1)!,
  ];
}

List<String> _methods(String stripped, int braceIndex) {
  final names = <String>[];
  var depth = 0;
  for (var i = braceIndex; i < stripped.length; i++) {
    final char = stripped[i];
    if (char == '{') {
      depth++;
    } else if (char == '}') {
      depth--;
      if (depth == 0) break;
    } else if (char == '(' && depth == 1) {
      final name = _identifierBefore(stripped, i);
      if (name != null && !_noiseMethod.contains(name)) names.add(name);
    }
  }
  return names;
}

List<Span> _buildSpans(String stripped) {
  final spans = <Span>[];
  final pattern = RegExp(r'\b(?:Widget\s+build\s*\(|build\s*\(\s*BuildContext\b)');
  for (final match in pattern.allMatches(stripped)) {
    final brace = stripped.indexOf('{', match.end);
    if (brace < 0) continue;
    var depth = 0;
    var end = brace;
    for (var i = brace; i < stripped.length; i++) {
      if (stripped[i] == '{') {
        depth++;
      } else if (stripped[i] == '}') {
        depth--;
        if (depth == 0) {
          end = i;
          break;
        }
      }
    }
    spans.add(Span(lineOf(stripped, brace), lineOf(stripped, end)));
  }
  return spans;
}

String? _identifierBefore(String source, int index) {
  var i = index - 1;
  while (i >= 0 && source[i].trim().isEmpty) {
    i--;
  }
  final end = i + 1;
  while (i >= 0 && _isIdent(source[i])) {
    i--;
  }
  if (end == i + 1) return null;
  return source.substring(i + 1, end);
}

bool _isIdent(String char) {
  final code = char.codeUnitAt(0);
  return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || char == '_';
}

const _noiseMethod = {
  'if',
  'for',
  'while',
  'switch',
  'catch',
  'return',
};
