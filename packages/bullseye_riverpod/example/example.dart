import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_riverpod/bullseye_riverpod.dart';

void main() {
  const source = '''
sealed class ProfileState {}

final class ProfileView {
  AsyncValue<ProfileState>? state;
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.map((hit) => hit.rule).join(', ')}');
}
