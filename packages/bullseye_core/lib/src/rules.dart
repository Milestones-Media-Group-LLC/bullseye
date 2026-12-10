import 'model.dart';

class LineRule {
  LineRule({
    required this.group,
    required this.rule,
    required String pattern,
    required this.fix,
    this.inBuild = false,
    this.inStrings = false,
    bool caseSensitive = true,
  }) : pattern = RegExp(pattern, caseSensitive: caseSensitive);

  final String group;
  final String rule;
  final RegExp pattern;
  final String fix;
  final bool inBuild;

  /// Also match string contents, for rules about user-visible text.
  /// Comments never match.
  final bool inStrings;
}

/// Applies line rules. One hit per rule per line.
List<Hit> scanLines(ParsedFile file, List<LineRule> rules) {
  final hits = <Hit>[];
  final seen = <String>{};
  final codeLines = file.code.split('\n');
  final textLines = file.codeAndStrings.split('\n');
  for (var index = 0; index < codeLines.length; index++) {
    final lineNo = index + 1;
    for (final rule in rules) {
      final line = rule.inStrings ? textLines[index] : codeLines[index];
      if (!rule.pattern.hasMatch(line)) continue;
      if (rule.inBuild && !file.buildSpans.any((span) => span.contains(lineNo))) continue;
      if (!seen.add('${rule.rule}:$lineNo')) continue;
      final match = rule.pattern.firstMatch(line)!;
      hits.add(Hit(group: rule.group, rule: rule.rule, file: file.path, line: lineNo,
          fix: rule.fix, evidence: 'pattern match at column ${match.start + 1}'));
    }
  }
  return hits;
}

bool imports(ParsedFile file, String fragment) => file.imports.any((uri) => uri.contains(fragment));
