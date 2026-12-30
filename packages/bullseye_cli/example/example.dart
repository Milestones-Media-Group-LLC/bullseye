import 'dart:io';

import 'package:bullseye_cli/bullseye_cli.dart';

void main() {
  stdout.writeln('Bundled plugins: ${bullseyePlugins.length}');
  stdout.writeln(
    'Registered rules: ${bullseyeRuleRegistry.definitions.length}',
  );
  final exitCode = runCli(const ['--help'], write: stdout.writeln);
  stdout.writeln('Exit code: $exitCode');
}
