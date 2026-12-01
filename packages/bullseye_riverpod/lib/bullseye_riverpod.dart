import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = RiverpodPlugin();

class RiverpodPlugin extends BullseyePlugin {
  const RiverpodPlugin()
      : super(
          id: 'riverpod',
          advice: 'Notifier of the sealed union, ConsumerWidget view',
        );

  @override
  String? stackOf(String pubspec) {
    if (pubspec.contains('flutter_riverpod') || pubspec.contains('hooks_riverpod') || pubspec.contains('\nriverpod:')) {
      return id;
    }
    return null;
  }

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name == 'ChangeNotifier') return null;
    if (name == 'ConsumerWidget' || name == 'ConsumerStatefulWidget' || name == 'HookConsumerWidget') return id;
    if (name.contains('Notifier')) return id;
    return null;
  }

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'flutter_riverpod') || imports(file, 'hooks_riverpod')) owners.add('imports riverpod');
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hits = scanLines(file, [
      LineRule(
        group: 'state',
        rule: 'state.async_value_and_union',
        pattern: r'\bAsyncValue\s*<',
        fix: 'Do not wrap a union that already has loading and failed in AsyncValue. Pick the union.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.riverpod.state_provider',
        pattern: r'\b(StateProvider|StateNotifierProvider)\b',
        fix: 'A Notifier holds the sealed union. StateProvider is a single value, which becomes flag soup.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.riverpod.watch_in_callback',
        pattern: r'ref\.watch\([^)]*\).*(onPressed|onTap|onRefresh)|(onPressed|onTap|onRefresh).*ref\.watch\(',
        fix: 'ref.watch in build. ref.read of the notifier inside the callback.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.riverpod.family_without_autodispose',
        pattern: r'(Provider|NotifierProvider)\.family\b',
        fix: 'Family providers for a screen id are autoDispose, unless a documented cache must outlive the screen.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.riverpod.hooks_state',
        pattern: r'\buseState\s*<',
        fix: 'useState is local widget state. The screen mode stays in the Notifier.',
      ),
    ]);
    hits.removeWhere((hit) => hit.rule == 'state.riverpod.family_without_autodispose' && _line(file, hit.line).contains('autoDispose'));
    for (final span in file.buildSpans) {
      final body = _span(file, span);
      if (body.contains('ref.read(') && !body.contains('.notifier')) {
        hits.add(Hit(
          group: 'state',
          rule: 'state.riverpod.read_in_build',
          file: file.path,
          line: span.startLine,
          fix: 'ref.watch the union in build. ref.read is for the notifier, inside a callback.',
        ));
        break;
      }
    }
    if (RegExp(r'\bclass\s+App(Notifier|Controller)\b').hasMatch(file.source)) {
      hits.add(Hit(
        group: 'state',
        rule: 'state.riverpod.god_notifier',
        file: file.path,
        line: 1,
        fix: 'One notifier per screen. An app notifier is the god object.',
      ));
    }
    return hits;
  }
}

String _line(ParsedFile file, int line) {
  final lines = file.source.split('\n');
  if (line < 1 || line > lines.length) return '';
  return lines[line - 1];
}

String _span(ParsedFile file, Span span) {
  final lines = file.source.split('\n');
  final end = span.endLine > lines.length ? lines.length : span.endLine;
  return lines.sublist(span.startLine - 1, end).join('\n');
}
