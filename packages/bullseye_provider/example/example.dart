import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_provider/bullseye_provider.dart';

void main() {
  const source = '''
class AppState extends ChangeNotifier {
  final items = <String>[];

  void add(String item) {
    items.add(item);
    notifyListeners();
  }
}
''';

  final parsed = parseDart('lib/sample.dart', source);
  final hits = bullseyePlugin.scan(parsed);
  stdout.writeln('Plugin: ${bullseyePlugin.id}');
  stdout.writeln('Rules: ${bullseyePlugin.ruleDefinitions.length}');
  stdout.writeln('Findings: ${hits.map((hit) => hit.rule).join(', ')}');
}
