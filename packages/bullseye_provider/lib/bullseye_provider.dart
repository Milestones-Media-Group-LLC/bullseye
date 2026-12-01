import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = ProviderPlugin();

class ProviderPlugin extends BullseyePlugin {
  const ProviderPlugin()
      : super(
          id: 'provider',
          advice: 'ChangeNotifier holding the sealed union, Consumer view',
        );

  @override
  String? stackOf(String pubspec) => RegExp(r'^\s+provider\s*:', multiLine: true).hasMatch(pubspec) ? id : null;

  @override
  String? ownerOf(TypeDecl type) => type.supertype == 'ChangeNotifier' ? id : null;

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'package:provider/')) owners.add('imports provider');
    if (file.source.contains('ChangeNotifierProvider') || file.source.contains('Consumer<')) owners.add('provider');
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hits = scanLines(file, [
      LineRule(
        group: 'state',
        rule: 'state.app_god',
        pattern: r'\bclass\s+(AppState|ApplicationState|MainState)\s+extends\s+ChangeNotifier\b',
        fix: 'One ChangeNotifier per screen, holding that screen\'s union. Not one model for the app.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.provider.listen',
        pattern: r'\bProvider\.of\s*<',
        fix: 'context.watch or Consumer in build. context.read in a callback. Provider.of without listen: false throws from initState.',
      ),
    ]);
    if (file.source.contains('notifyListeners(') && RegExp(r'\.(add|remove)\(').hasMatch(file.source)) {
      hits.add(Hit(
        group: 'state',
        rule: 'state.provider.mutate',
        file: file.path,
        line: 1,
        fix: 'Assign a new subtype, then notifyListeners. Mutating a list in place hides illegal states.',
      ));
    }
    return hits;
  }
}
