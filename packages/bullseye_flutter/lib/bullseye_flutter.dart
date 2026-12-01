import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = FlutterPlugin();

class FlutterPlugin extends BullseyePlugin {
  const FlutterPlugin()
      : super(
          id: 'flutter',
          advice: 'StatefulWidget owns the union, StatelessWidget draws the switch',
        );

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name == 'StatefulWidget' || name == 'State') return 'stateful';
    if (name == 'StatelessWidget') return 'stateless';
    return null;
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hits = scanLines(file, [
      LineRule(
        group: 'state',
        rule: 'state.future_builder',
        pattern: r'\b(FutureBuilder|StreamBuilder)\s*[<(]',
        fix: 'The screen mode is a sealed union on an owner, not a builder widget.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.controller_in_build',
        pattern: r'\b(TextEditingController|ScrollController|FocusNode|TabController|AnimationController)\s*\(',
        fix: 'Create it in initState and dispose it. A build method that constructs it leaks and resets the cursor.',
        inBuild: true,
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.screenutil',
        pattern: r'flutter_screenutil|ScreenUtilInit|\.w\b|\.sp\b',
        fix: 'Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.shrink_wrap',
        pattern: r'shrinkWrap\s*:\s*true',
        fix: 'Give the list a bounded viewport. shrinkWrap is an overflow hack, not a layout.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.greeting',
        pattern: 'Welcome back|Hello,\\s|Good (morning|evening)',
        fix: 'The title is the page or the period.',
        caseSensitive: false,
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.exception_string',
        pattern: r'''(e|err|error|exception)\.toString\(\)|['"]Something went wrong''',
        fix: 'One sentence the person can act on, plus a retry. Never the exception text.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.media_query_size',
        pattern: r'MediaQuery\.of\([^)]*\)\.size',
        fix: 'Use the constraint you were given, or MediaQuery.sizeOf when size is really the input.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.emoji_icon',
        pattern: r'''Text\(\s*['"][^'"]*[👋✨🚀🔥💰📈⚠️]''',
        fix: 'Emoji is not an icon. Use the one icon family, or none.',
      ),
    ]);
    if (file.source.contains('await ') && file.source.contains('setState(') && !file.source.contains('mounted')) {
      hits.add(Hit(
        group: 'logic',
        rule: 'logic.await_setstate_without_mounted',
        file: file.path,
        line: 1,
        fix: 'After every await, return if the state is not mounted, then setState the next subtype.',
      ));
    }
    if (file.source.contains('setState(') &&
        (file.source.contains('ref.watch') ||
            file.source.contains('context.watch') ||
            file.source.contains('BlocBuilder') ||
            file.source.contains('Provider.of'))) {
      hits.add(Hit(
        group: 'state',
        rule: 'state.double_owner',
        file: file.path,
        line: 1,
        fix: 'One owner. The notifier, bloc, cubit, or ChangeNotifier holds the union. The widget does not also setState a copy of it.',
      ));
    }
    return hits;
  }
}
