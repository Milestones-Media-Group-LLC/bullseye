import 'dart:io';

import 'package:bullseye_plugin/bullseye_plugin.dart';

/// Enable this plugin in your project's `analysis_options.yaml`:
///
/// ```yaml
/// plugins:
///   bullseye_plugin: ^0.1.0
/// ```
void main() {
  stdout.writeln('Analysis server plugin: ${plugin.name}');
}
