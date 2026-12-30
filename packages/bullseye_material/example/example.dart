import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_material/bullseye_material.dart';

void main() {
  const source = '''
import 'package:flutter/material.dart';

class SampleLoader extends StatelessWidget {
  const SampleLoader({super.key});

  @override
  Widget build(BuildContext context) => const CircularProgressIndicator();
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.map((hit) => hit.rule).join(', ')}');
}
