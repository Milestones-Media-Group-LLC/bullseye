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
    bool unicode = false,
  }) : pattern = RegExp(
         pattern,
         caseSensitive: caseSensitive,
         unicode: unicode,
       );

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
      if (rule.inBuild &&
          !file.buildSpans.any((span) => span.contains(lineNo))) {
        continue;
      }
      if (!seen.add('${rule.rule}:$lineNo')) continue;
      final match = rule.pattern.firstMatch(line)!;
      hits.add(
        Hit(
          group: rule.group,
          rule: rule.rule,
          file: file.path,
          line: lineNo,
          fix: rule.fix,
          evidence: 'pattern match at column ${match.start + 1}',
        ),
      );
    }
  }
  return hits;
}

final _ignoreComment = RegExp(r'//\s*ignore(_for_file)?\s*:(.*)');

/// Drops hits the analyzer would drop, so the CLI and MCP agree with the
/// analyzer plugin: `// ignore: bullseye_plugin/<code>` on the line or alone
/// on the line above, and `// ignore_for_file: bullseye_plugin/<code>`.
List<Hit> dropIgnored(ParsedFile file, List<Hit> hits) {
  if (hits.isEmpty || !file.source.contains('bullseye_plugin/')) return hits;
  final raw = file.source.split('\n');
  final text = file.codeAndStrings.split('\n');
  final forFile = <String>{};
  final byLine = <int, Set<String>>{};
  for (var index = 0; index < raw.length; index++) {
    for (final match in _ignoreComment.allMatches(raw[index])) {
      // A comment is blank in codeAndStrings; the same text in a string is not.
      if (text[index].length > match.start && text[index][match.start] != ' ') {
        continue;
      }
      final codes = match
          .group(2)!
          .split(',')
          .map((code) => code.trim().toLowerCase());
      if (match.group(1) != null) {
        forFile.addAll(codes);
      } else {
        final alone = raw[index].trimLeft().startsWith('//');
        byLine
            .putIfAbsent(alone ? index + 2 : index + 1, () => {})
            .addAll(codes);
      }
    }
  }
  return [
    for (final hit in hits)
      if (!{
        ...forFile,
        ...?byLine[hit.line],
      }.contains('bullseye_plugin/${hit.rule.replaceAll('.', '_')}'))
        hit,
  ];
}

bool imports(ParsedFile file, String fragment) =>
    file.imports.any((uri) => uri.contains(fragment));

/// Material also ships as `package:material_ui`, which `flutter create` uses
/// from Flutter 3.50.
bool importsMaterial(ParsedFile file) =>
    imports(file, 'package:flutter/material.dart') ||
    imports(file, 'package:material_ui/');

/// Cupertino also ships as `package:cupertino_ui`.
bool importsCupertino(ParsedFile file) =>
    imports(file, 'package:flutter/cupertino.dart') ||
    imports(file, 'package:cupertino_ui/');
