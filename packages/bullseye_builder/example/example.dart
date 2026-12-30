import 'dart:io';

import 'package:bullseye_builder/generate.dart';

void main() {
  const yaml = '''
plugins:
  - bullseye_flutter
  - bullseye_riverpod
''';

  final generated = generateRegistry(yaml);
  stdout.writeln(generated);
}
