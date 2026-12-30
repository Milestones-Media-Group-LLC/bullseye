import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';

void main() {
  const source = '''
sealed class CounterState {}

final class CounterReady extends CounterState {
  CounterReady(this.value);
  final int value;
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = languagePlugin.scan(parsed);
  final types = parsed.types.map((type) => type.name).join(', ');
  stdout.writeln('Types: $types');
  stdout.writeln('Hits: ${hits.length}');
}
