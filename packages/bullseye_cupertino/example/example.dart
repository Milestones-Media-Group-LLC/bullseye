import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_cupertino/bullseye_cupertino.dart';

void main() {
  const source = '''
import 'package:flutter/cupertino.dart';

class SampleSpinner extends StatelessWidget {
  const SampleSpinner({super.key});

  @override
  Widget build(BuildContext context) => const CupertinoActivityIndicator();
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.map((hit) => hit.rule).join(', ')}');
}
