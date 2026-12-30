/// Collapses `dart analyze --format=machine` (or `flutter analyze --machine`)
/// into a short verdict. The agent reads this, not the raw log.
String summarizeAnalyze(String raw) {
  final issues = <_Issue>[];
  for (final line in raw.split('\n')) {
    if (line.trim().isEmpty) continue;
    final parts = line.split('|');
    if (parts.length < 8) continue;
    issues.add(
      _Issue(
        severity: parts[0],
        code: parts[2],
        file: _shortFile(parts[3]),
        line: int.tryParse(parts[4]) ?? 0,
        message: parts.sublist(7).join('|').trim(),
      ),
    );
  }
  if (issues.isEmpty) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase().contains('no issues found')) {
      return 'analyze: no issues.';
    }
    return 'analyze: input was not machine format. Re-run `dart analyze --format=machine` and pass that file. Do not paste the console log.';
  }

  final byCode = <String, List<_Issue>>{};
  for (final issue in issues) {
    byCode.putIfAbsent(issue.code, () => []).add(issue);
  }
  final codes = byCode.keys.toList()
    ..sort((a, b) {
      final aError = byCode[a]!.any((issue) => issue.severity == 'ERROR');
      final bError = byCode[b]!.any((issue) => issue.severity == 'ERROR');
      if (aError != bError) return aError ? -1 : 1;
      return byCode[b]!.length.compareTo(byCode[a]!.length);
    });

  final errors = issues.where((issue) => issue.severity == 'ERROR').length;
  final warnings = issues.where((issue) => issue.severity == 'WARNING').length;
  final buffer = StringBuffer()
    ..writeln(
      'analyze: ${issues.length} issues ($errors errors, $warnings warnings) across ${issues.map((issue) => issue.file).toSet().length} files.',
    )
    ..writeln('Read the locations below. Do not open the raw log.');
  for (final code in codes.take(15)) {
    final group = byCode[code]!;
    final severity = group.first.severity;
    buffer.writeln('- $severity $code ×${group.length}');
    for (final issue in group.take(3)) {
      buffer.writeln('  ${issue.file}:${issue.line} ${issue.message}');
    }
    if (group.length > 3) buffer.writeln('  ${group.length - 3} more');
  }
  if (codes.length > 15) {
    buffer.writeln('- ${codes.length - 15} more codes omitted');
  }
  return buffer.toString().trimRight();
}

class _Issue {
  const _Issue({
    required this.severity,
    required this.code,
    required this.file,
    required this.line,
    required this.message,
  });

  final String severity;
  final String code;
  final String file;
  final int line;
  final String message;
}

String _shortFile(String path) {
  final normalized = path.replaceAll('\\', '/');
  final marker = normalized.lastIndexOf('/lib/');
  if (marker >= 0) return normalized.substring(marker + 1);
  final test = normalized.lastIndexOf('/test/');
  if (test >= 0) return normalized.substring(test + 1);
  return normalized.split('/').last;
}
