import 'dart:convert';

/// Collapses `dart test --reporter json` (or `flutter test --reporter json`)
/// into the failing tests only.
String summarizeTests(String raw) {
  final names = <int, String>{};
  final errors = <int, List<String>>{};
  final stacks = <int, String>{};
  final failed = <int>{};
  var passed = 0;
  var sawJson = false;

  for (final line in raw.split('\n')) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('{')) continue;
    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      continue;
    }
    if (decoded is! Map<String, Object?>) continue;
    sawJson = true;
    final type = decoded['type'];
    if (type == 'testStart') {
      final test = decoded['test'];
      if (test is Map<String, Object?>) {
        final id = test['id'];
        final name = test['name'];
        if (id is int && name is String) names[id] = name;
      }
    } else if (type == 'error') {
      final id = decoded['testID'];
      if (id is int) {
        final error = '${decoded['error'] ?? ''}'.trim();
        errors.putIfAbsent(id, () => []).add(error.split('\n').first);
        final stack = '${decoded['stackTrace'] ?? ''}';
        final frame = _frame(stack);
        if (frame != null) stacks[id] = frame;
      }
    } else if (type == 'testDone') {
      final id = decoded['testID'];
      final result = decoded['result'];
      if (id is int && result == 'success') passed++;
      if (id is int && (result == 'failure' || result == 'error')) {
        failed.add(id);
      }
    }
  }

  if (!sawJson) {
    return 'test: input was not `dart test --reporter json`. Re-run with that reporter. Do not paste the expanded log.';
  }
  if (failed.isEmpty) {
    return 'test: $passed passed, 0 failed.';
  }

  final buffer = StringBuffer()
    ..writeln(
      'test: $passed passed, ${failed.length} failed. Showing failures only.',
    );
  for (final id in failed) {
    buffer.writeln('- ${names[id] ?? 'test $id'}');
    if (stacks[id] case final frame?) buffer.writeln('  $frame');
    for (final error in (errors[id] ?? const <String>[]).take(2)) {
      buffer.writeln('  $error');
    }
  }
  return buffer.toString().trimRight();
}

String? _frame(String stack) {
  final match = RegExp(r'([A-Za-z0-9_./\\-]+\.dart:\d+:\d+)').firstMatch(stack);
  return match?.group(1);
}
