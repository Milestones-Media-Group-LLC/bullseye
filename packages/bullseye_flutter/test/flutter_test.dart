import 'package:bullseye_flutter/bullseye_flutter.dart';
import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  test('a controller constructed in build is a flutter rule', () {
    final parsed = parseDart('lib/a.dart', '''
class Page extends StatelessWidget {
  Widget build(BuildContext context) {
    final c = TextEditingController();
    return Text(c.text);
  }
}
''');
    expect(
      bullseyePlugin.scan(parsed).map((hit) => hit.rule),
      contains('state.controller_in_build'),
    );
    expect(bullseyePlugin.ownerOf(parsed.types.single), 'stateless');
  });

  group('logic.await_setstate_without_mounted', () {
    test(
      'triggers on Flutter State with await and setState without mounted',
      () {
        final parsed = parseDart('lib/page.dart', '''
class _PageState extends State<Page> {
  Future<void> load() async {
    await Future<void>.delayed(Duration.zero);
    setState(() {});
  }
}
''');
        expect(
          bullseyePlugin.scan(parsed).map((hit) => hit.rule),
          contains('logic.await_setstate_without_mounted'),
        );
      },
    );

    test('does not trigger on pure-Dart class with await and _setState', () {
      final parsed = parseDart('lib/service.dart', '''
class Service {
  Future<void> close() async {
    await _changes.close();
    _setState(0);
  }
}
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('logic.await_setstate_without_mounted')),
      );
    });
  });

  group('ux.exception_string', () {
    test('triggers in Flutter UI file', () {
      final parsed = parseDart('lib/view.dart', '''
import 'package:flutter/material.dart';

String formatError(Object error) => error.toString();
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.exception_string'),
      );
    });

    test('does not trigger in pure-Dart file without Flutter import', () {
      final parsed = parseDart('lib/logger.dart', '''
String formatError(Object error) => error.toString();
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('ux.exception_string')),
      );
    });

    test('does not trigger on identifiers ending in e such as runtimeType.toString()', () {
      final parsed = parseDart('lib/view.dart', '''
import 'package:flutter/material.dart';

String describe(Object value) => value.runtimeType.toString();
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('ux.exception_string')),
      );
    });
  });

  test('line rules respect word boundaries', () {
    final parsed = parseDart('lib/view.dart', '''
import 'package:flutter/material.dart';

Object f(BuildContext context) {
  final s = MyMediaQuery.of(context).size;
  final t = MediaQuery.of(context).sizeOf;
  final w = myText('🔥');
  return [s, t, w];
}
''');
    expect(
      bullseyePlugin.scan(parsed).map((hit) => hit.rule),
      isNot(anyOf(contains('ux.media_query_size'), contains('ux.emoji_icon'))),
    );
  });

  group('ux.screenutil', () {
    test('triggers on .w and .sp with Flutter import', () {
      final parsed = parseDart('lib/box.dart', '''
import 'package:flutter/widgets.dart';

double width(dynamic x) => x.w + x.sp;
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.screenutil'),
      );
    });

    test('triggers on .w and .sp with flutter_screenutil import', () {
      final parsed = parseDart('lib/scale.dart', '''
import 'package:flutter_screenutil/flutter_screenutil.dart';

double width(dynamic x) => x.w;
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.screenutil'),
      );
    });

    test(
      'triggers on ScreenUtilInit even without Flutter or screenutil import',
      () {
        final parsed = parseDart('lib/init.dart', '''
final widget = ScreenUtilInit();
''');
        expect(
          bullseyePlugin.scan(parsed).map((hit) => hit.rule),
          contains('ux.screenutil'),
        );
      },
    );

    test('does not trigger on .w or .sp in pure-Dart file without Flutter or screenutil import', () {
      final parsed = parseDart('lib/vector.dart', '''
double dot(dynamic a, dynamic b) => a.w + b.sp;
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('ux.screenutil')),
      );
    });
  });

  group('comments and strings', () {
    Set<String> rulesIn(String source) => bullseyePlugin
        .scan(parseDart('lib/view.dart', source))
        .map((hit) => hit.rule)
        .toSet();

    test('text rules read strings but not comments', () {
      final rules = rulesIn('''
import 'package:flutter/material.dart';
// Text('🚀 Welcome back') was the old header.
final header = Text('Welcome back');
''');
      expect(rules, contains('ux.greeting'));
      expect(rules, isNot(contains('ux.emoji_icon')));
    });

    test('a state owner named only in a comment is not a second owner', () {
      final rules = rulesIn('''
import 'package:flutter/material.dart';
class _PageState extends State<Page> {
  // TODO: replace setState with ref.watch(counterProvider).
  void bump() => setState(() => count++);
}
''');
      expect(rules, isNot(contains('state.double_owner')));
    });

    test('a mounted check in a comment does not hide the missing guard', () {
      final rules = rulesIn('''
import 'package:flutter/material.dart';
class _PageState extends State<Page> {
  Future<void> load() async {
    await fetch();
    setState(() {}); // should check mounted first
  }
}
''');
      expect(rules, contains('logic.await_setstate_without_mounted'));
    });

    test('the screenutil import line still counts', () {
      final hits = bullseyePlugin.scan(
        parseDart('lib/scale.dart', '''
import 'package:flutter_screenutil/flutter_screenutil.dart';
'''),
      );
      expect(
        hits.map((hit) => (hit.rule, hit.line)),
        contains(('ux.screenutil', 1)),
      );
    });
  });

  group('Flutter 3.50 apps', () {
    test('material_ui and ConsumerState count as Flutter UI', () {
      final parsed = parseDart('lib/sheet.dart', r'''
import 'package:material_ui/material_ui.dart';
class _SheetState extends ConsumerState<Sheet> {
  Future<void> save() async {
    await ref.read(p.notifier).save();
    setState(() {});
  }
  Widget build(BuildContext context) => Text('Failed: ${error.toString()}');
}
''');
      final hits = bullseyePlugin
          .scan(parsed)
          .map((hit) => (hit.rule, hit.line))
          .toSet();
      expect(
        hits,
        containsAll([
          ('logic.await_setstate_without_mounted', 5),
          ('ux.exception_string', 7),
        ]),
      );
    });

    test('a second owner is judged per State class, not per file', () {
      final parsed = parseDart('lib/screen.dart', '''
import 'package:material_ui/material_ui.dart';
class _FormState extends State<Form> {
  void pick() => setState(() => day++);
}
class _BoardState extends ConsumerState<Board> {
  Widget build(BuildContext context) => Text(ref.watch(board).title);
}
class _MixedState extends ConsumerState<Mixed> {
  void bump() => setState(() => count++);
  Widget build(BuildContext context) => Text(ref.watch(board).title);
}
''');
      final owners = bullseyePlugin
          .scan(parsed)
          .where((hit) => hit.rule == 'state.double_owner')
          .map((hit) => hit.line);
      expect(owners, [8]);
    });

    test(
      'any emoji in a Text is an emoji icon, but a copyright sign is not',
      () {
        final parsed = parseDart('lib/title.dart', '''
import 'package:material_ui/material_ui.dart';
final a = Text('My Pantry 🥫');
final b = Text('© 2026 Pantry');
final c = Text('Pantry™');
''');
        final lines = bullseyePlugin
            .scan(parsed)
            .where((hit) => hit.rule == 'ux.emoji_icon')
            .map((hit) => hit.line);
        expect(lines, [2]);
      },
    );
  });

  group('syntax rules', () {
    test('ux.shrink_wrap flags scrollables only, by constructor', () {
      final parsed = parseDart('lib/list.dart', '''
import 'package:flutter/material.dart';
final a = ListView(shrinkWrap: true);
final b = ListView.builder(shrinkWrap: true, itemBuilder: build);
final c = MfeColumn(shrinkWrap: true);
final d = GridView.count(shrinkWrap: false, crossAxisCount: 2);
''');
      final lines = bullseyePlugin
          .scan(parsed)
          .where((hit) => hit.rule == 'ux.shrink_wrap')
          .map((hit) => hit.line);
      expect(lines, [2, 3]);
    });

    test(
      'ux.exception_string skips exception text shown only in debug builds',
      () {
        final parsed = parseDart('lib/fallback.dart', r'''
import 'package:flutter/material.dart';
Widget a(Object error) => Text(error.toString());
Widget b(Object error) => Column(children: [if (kDebugMode) Text(error.toString())]);
Widget c(Object error) => Text(kDebugMode ? error.toString() : 'Try again.');
Widget d(Object error) => Text(!kDebugMode ? error.toString() : 'Try again.');
Widget e(AsyncSnapshot<int> snapshot) => Text(snapshot.error.toString());
''');
        final lines = bullseyePlugin
            .scan(parsed)
            .where((hit) => hit.rule == 'ux.exception_string')
            .map((hit) => hit.line);
        expect(lines, [2, 5, 6]);
      },
    );

    test('a mounted check after the await clears setState; a sync listener never needs one', () {
      final parsed = parseDart('lib/form.dart', '''
import 'package:flutter/material.dart';
class _FormState extends State<Form> {
  void _changed() { if (mounted) setState(() {}); }
  void _listener() => setState(() {});
  Future<void> save() async {
    await repo.save();
    if (!mounted) return;
    setState(() {});
  }
  Future<void> load() async {
    setState(() {});
    await repo.load();
    setState(() {});
  }
}
''');
      final lines = bullseyePlugin
          .scan(parsed)
          .where((hit) => hit.rule == 'logic.await_setstate_without_mounted')
          .map((hit) => hit.line);
      expect(lines, [13]);
    });

    test('state.double_owner needs a real store read, not a name ending in Provider', () {
      final parsed = parseDart('lib/host.dart', '''
import 'package:flutter/material.dart';
class _HostState extends State<Host> {
  void _changed() => setState(() {});
  Widget build(BuildContext context) => Text(MicroScopeProvider.of(context).name);
}
class _ListState extends State<ItemList> {
  void _changed() => setState(() {});
  Widget build(BuildContext context) => Text(Provider.of<Items>(context).name);
}
''');
      final lines = bullseyePlugin
          .scan(parsed)
          .where((hit) => hit.rule == 'state.double_owner')
          .map((hit) => hit.line);
      expect(lines, [6]);
    });

    group('logic.shell_modal_above_navigator', () {
      test('flags bare context in showModalBottomSheet and showDialog inside *Shell widgets and MaterialApp.router builder', () {
        final parsed = parseDart('lib/studio_shell.dart', '''
import 'package:flutter/material.dart';

class JfStudioShell extends StatefulWidget {
  const JfStudioShell({super.key, this.navigatorKey, required this.child});
  final GlobalKey<NavigatorState>? navigatorKey;
  final Widget child;
  @override
  State<JfStudioShell> createState() => _JfStudioShellState();
}

class _JfStudioShellState extends State<JfStudioShell> {
  void _openSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const SizedBox.shrink(),
    );
  }

  void _openAlert() {
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class CustomFrame extends StatelessWidget {
  const CustomFrame({super.key, required this.child});
  final Widget child;
  void open(BuildContext context) {
    showDialog<void>(context: context, builder: (_) => const AlertDialog());
  }
  @override
  Widget build(BuildContext context) => child;
}

Widget buildApp(RouterConfig<Object> config) {
  return MaterialApp.router(
    routerConfig: config,
    builder: (context, child) => CustomFrame(child: child ?? const SizedBox.shrink()),
  );
}
''');
        final hits = bullseyePlugin
            .scan(parsed)
            .where((hit) => hit.rule == 'logic.shell_modal_above_navigator')
            .toList();
        expect(hits, hasLength(3));
        expect(hits.map((h) => h.line), [13, 20, 34]);
      });

      test('passes when shell resolves Navigator.maybeOf(context) or navigatorKey?.currentContext and ignores normal screens', () {
        final parsed = parseDart('lib/studio_shell_safe.dart', '''
import 'package:flutter/material.dart';

class JfStudioShell extends StatefulWidget {
  const JfStudioShell({super.key, this.navigatorKey, required this.child});
  final GlobalKey<NavigatorState>? navigatorKey;
  final Widget child;
  @override
  State<JfStudioShell> createState() => _JfStudioShellState();
}

class _JfStudioShellState extends State<JfStudioShell> {
  BuildContext? _resolveModalContext() =>
      Navigator.maybeOf(context)?.context ?? widget.navigatorKey?.currentContext;

  void _openSafeHelper() {
    final modalContext = _resolveModalContext();
    if (modalContext == null) return;
    showModalBottomSheet<void>(
      context: modalContext,
      builder: (_) => const SizedBox.shrink(),
    );
  }

  void _openSafeInline() {
    final nav = Navigator.maybeOf(context);
    if (nav == null) return;
    showDialog<void>(context: context, builder: (_) => const AlertDialog());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class NormalPage extends StatelessWidget {
  const NormalPage({super.key});
  void _open(BuildContext context) {
    showModalBottomSheet<void>(context: context, builder: (_) => const SizedBox.shrink());
  }
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''');
        final hits = bullseyePlugin
            .scan(parsed)
            .where((hit) => hit.rule == 'logic.shell_modal_above_navigator');
        expect(hits, isEmpty);
      });
    });
  });
}
