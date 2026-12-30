import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_getx/bullseye_getx.dart';

void main() {
  const source = '''
class CounterController {
  final count = 0.obs;
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.map((hit) => hit.rule).join(', ')}');
}
