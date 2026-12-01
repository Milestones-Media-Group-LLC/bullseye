import 'model.dart';
import 'plugin.dart';
import 'rules.dart';

/// Language rules. They apply to every Dart file, Flutter or not.
class CorePlugin extends BullseyePlugin {
  const CorePlugin() : super(id: 'core', advice: '');

  @override
  String? ownerOf(TypeDecl type) => type.isSealed ? 'sealed-state' : null;

  @override
  List<Hit> scan(ParsedFile file) {
    return scanLines(file, [
      LineRule(
        group: 'state',
        rule: 'state.flag_soup',
        pattern: r'\bbool\s+(isLoading|hasError|isError|isBusy)\b',
        fix: 'Replace the flag with a sealed subtype. Loading and failure carry only their own data.',
      ),
      LineRule(
        group: 'logic',
        rule: 'logic.empty_catch',
        pattern: r'catch\s*\(\s*_',
        fix: 'The failed arm of the union, or rethrow. An empty catch hides the failure.',
      ),
      LineRule(
        group: 'logic',
        rule: 'logic.print',
        pattern: r'\b(print|debugPrint)\s*\(',
        fix: 'Remove it. Logs are not a UI.',
      ),
      LineRule(
        group: 'logic',
        rule: 'logic.fake_delay',
        pattern: r'\bFuture\.delayed\s*\(',
        fix: 'Wait on the real load. A delay exists so a spinner can be seen.',
      ),
    ]);
  }
}

const BullseyePlugin languagePlugin = CorePlugin();
