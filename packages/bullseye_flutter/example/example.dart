import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_flutter/bullseye_flutter.dart';

void main() {
  const source = '''
import 'package:flutter/widgets.dart';

class SampleBanner extends StatelessWidget {
  const SampleBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Text('Width: \$width');
  }
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.map((hit) => hit.rule).join(', ')}');
}
