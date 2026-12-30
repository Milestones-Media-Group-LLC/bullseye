import 'dart:io';

import 'package:bullseye_bloc/bullseye_bloc.dart';
import 'package:bullseye_core/bullseye_core.dart';

void main() {
  const source = '''
class ProfileBloc {}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.length}');
}
