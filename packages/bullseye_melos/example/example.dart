import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_melos/bullseye_melos.dart';

void main() {
  final hits = bullseyePlugin.scanWorkspace(
    Directory.current,
    const <ParsedFile>[],
  );
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.length}');
}
