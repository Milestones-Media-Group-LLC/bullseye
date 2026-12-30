import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  test('strings and comments do not become types', () {
    final parsed = parseDart('sample.dart', '''
class Real extends Parent {}
const hidden = "class Fake extends Parent {}";
// class Comment extends Parent {}
''');
    expect(parsed.types.map((type) => type.name), ['Real']);
    expect(parsed.types.single.supertype, 'Parent');
  });

  test('a doc comment does not hide class modifiers', () {
    final parsed = parseDart('lib/state.dart', '''
/// Every screen a person can see.
sealed class PantryState {}
''');
    expect(parsed.types.single.isSealed, isTrue);
  });

  test('language rules catch flag soup without a state package', () {
    final parsed = parseDart(
      'lib/a.dart',
      'class Model { bool isLoading = true; }\n',
    );
    final rules = languagePlugin.scan(parsed).map((hit) => hit.rule);
    expect(rules, contains('state.flag_soup'));
  });

  test('line rules match code, not comments or string contents', () {
    final parsed = parseDart('lib/a.dart', r'''
// print('commented out');
/* outer /* nested */ print('still a comment'); */
/// Call print(x) to debug.
const a = 'print(x)';
const b = r'print(x) \';
const c = """
print('multi-line string')
""";
void f(Object e) {
  final d = 'value: ${print(e)}';
  print(d);
}
''');
    final lines = languagePlugin
        .scan(parsed)
        .where((hit) => hit.rule == 'logic.print')
        .map((hit) => hit.line);
    expect(lines, [10, 11]);
  });

  test('analyze log collapses to codes', () {
    const raw = '''
ERROR|COMPILE_TIME_ERROR|UNDEFINED_GETTER|/app/lib/a.dart|10|2|3|The getter x is not defined
INFO|LINT|PREFER_CONST_CONSTRUCTORS|/app/lib/b.dart|3|1|8|Use const
''';
    expect(summarizeAnalyze(raw), contains('UNDEFINED_GETTER'));
    expect(summarizeAnalyze(''), 'analyze: no issues.');
  });

  test('test log keeps failures only', () {
    const raw = '''
{"type":"testStart","test":{"id":1,"name":"ok"}}
{"type":"testDone","testID":1,"result":"success"}
{"type":"testStart","test":{"id":2,"name":"bad"}}
{"type":"error","testID":2,"error":"Expected: a","stackTrace":"#0 t (test/a_test.dart:4:1)"}
{"type":"testDone","testID":2,"result":"failure"}
''';
    final summary = summarizeTests(raw);
    expect(summary, contains('bad'));
    expect(summary, isNot(contains('\nok')));
  });

  test('flag soup includes private and inferred flags', () {
    final parsed = parseDart('lib/a.dart', '''
class _FormState {
  bool _isSaving = false;
  var _isLoading = true;
  late bool hasError;
  bool loaded = false;
}
''');
    final lines = languagePlugin
        .scan(parsed)
        .where((hit) => hit.rule == 'state.flag_soup')
        .map((hit) => hit.line);
    expect(lines, [2, 3, 4]);
  });

  test('a fake delay is a hard-coded wait, with or without type arguments', () {
    final parsed = parseDart('lib/a.dart', '''
Future<void> a() => Future.delayed(const Duration(seconds: 2));
Future<void> b() => Future<void>.delayed(Duration(milliseconds: 800));
Future<List<int>> c() => Future<List<int>>.delayed(const Duration(seconds: 1), () => []);
Future<void> yieldTurn() => Future<void>.delayed(Duration.zero);
Future<void> zero() => Future.delayed(const Duration(seconds: 0));
Future<void> wait(Duration backoff) => Future<void>.delayed(backoff);
''');
    final hits = languagePlugin
        .scan(parsed)
        .where((hit) => hit.rule == 'logic.fake_delay');
    expect(hits.map((hit) => hit.line), [1, 2, 3]);
    expect(hits.every((hit) => hit.confidence == Confidence.syntactic), isTrue);
  });

  test('logic.empty_catch flags only a catch with no statements', () {
    final parsed = parseDart('lib/a.dart', '''
void a() {
  try { run(); } catch (_) {}
  try { run(); } catch (e) {
    // comment only
  }
  try { run(); } catch (_) { rethrow; }
  try { run(); } catch (error, stack) { report(error, stack); }
}
''');
    final lines = languagePlugin
        .scan(parsed)
        .where((hit) => hit.rule == 'logic.empty_catch')
        .map((hit) => hit.line);
    expect(lines, [2, 3]);
  });

  test(
    'the map drops hits the analyzer plugin would ignore, and only those',
    () {
      final root = Directory.systemTemp.createTempSync('bullseye-ignore');
      addTearDown(() => root.deleteSync(recursive: true));
      Directory('${root.path}/lib').createSync();
      File('${root.path}/lib/a.dart').writeAsStringSync(r'''
void f() {
  // ignore: bullseye_plugin/logic_print
  print('above');
  print('trailing'); // ignore: bullseye_plugin/logic_print
  // ignore: bullseye/logic_print
  print('wrong prefix');
  print('// ignore: bullseye_plugin/logic_print');
  print('plain');
}
''');
      File('${root.path}/lib/b.dart').writeAsStringSync('''
// ignore_for_file: bullseye_plugin/logic_print
void g() => print('anywhere');
''');
      final hits = mapDirectory(root).graph.hits
          .where((hit) => hit.rule == 'logic.print');
      expect(hits.map((hit) => '${hit.file}:${hit.line}'), [
        'lib/a.dart:6',
        'lib/a.dart:7',
        'lib/a.dart:8',
      ]);
    },
  );

  test('logic.empty_catch and logic.fake_delay skip test paths and require word boundaries', () {
    const source = '''
Future<void> poll() async {
  try {
    await Future<void>.delayed(const Duration(seconds: 1));
  } catch (_) {}
}
''';
    expect(
      languagePlugin
          .scan(parseDart('lib/service.dart', source))
          .map((h) => h.rule)
          .toSet(),
      {'logic.empty_catch', 'logic.fake_delay'},
    );
    for (final testPath in [
      'test/service_test.dart',
      'integration_test/flow_test.dart',
      'apps/rivet_app/test/service_test.dart',
      'apps/rivet_app/integration_test/flow_test.dart',
    ]) {
      expect(
        languagePlugin.scan(parseDart(testPath, source)).map((h) => h.rule),
        isEmpty,
        reason: testPath,
      );
    }
    final nonCatch = parseDart('lib/helper.dart', 'void uncatch(int _) {}\n');
    expect(
      languagePlugin.scan(nonCatch).map((h) => h.rule),
      isNot(contains('logic.empty_catch')),
    );
  });

  group('state.flag_soup AST inspection', () {
    List<Hit> flagSoupHits(String path, String source) => languagePlugin
        .scan(parseDart(path, source))
        .where((hit) => hit.rule == 'state.flag_soup')
        .toList();

    test(
      'declares EvidenceCapability.syntax and emits Confidence.syntactic hits',
      () {
        final def = languagePlugin.ruleDefinitions.singleWhere(
          (rule) => rule.id == 'state.flag_soup',
        );
        expect(def.requiredCapability, EvidenceCapability.syntax);
        expect(def.diagnosticName, 'state_flag_soup');
        expect(def.defaultSeverity, Severity.warning);

        final hits = flagSoupHits('lib/state.dart', '''
class _FormState {
  bool _loading = true;
}
''');
        expect(hits, hasLength(1));
        expect(hits.single.confidence, Confidence.syntactic);
        expect(hits.single.line, 2);
        expect(hits.single.evidence, contains('_loading'));
        expect(hits.single.evidence, contains('_FormState'));
      },
    );

    test('catches all four levite state-bag shapes from bullseye#86', () {
      final displayOutput = flagSoupHits('lib/display_output_state.dart', '''
class DisplayOutputState extends ChangeNotifier {
  bool _cleared = false;
  String? _activeCueId;
  SlideDocument? _document;
  String? _manifestPlanId;
  int? _manifestRevision;
}
''');
      expect(displayOutput, hasLength(1));
      expect(displayOutput.single.line, 2);
      expect(displayOutput.single.confidence, Confidence.syntactic);
      expect(displayOutput.single.evidence, contains('_cleared'));
      expect(displayOutput.single.evidence, contains('_activeCueId'));

      final events = flagSoupHits('lib/output_events.dart', '''
class OutputAckResult {
  const OutputAckResult({required this.cleared, this.activeCueId});
  final bool cleared;
  final String? activeCueId;
}

class OutputSlidePushedEvent {
  const OutputSlidePushedEvent({required this.cleared, this.activeCueId});
  final bool cleared;
  final String? activeCueId;
}

class DisplaySyncStatusEvent {
  const DisplaySyncStatusEvent({
    required this.ready,
    this.syncedCount,
    this.totalCount,
  });
  final bool ready;
  final int? syncedCount;
  final int? totalCount;
}
''');
      expect(events.map((hit) => hit.line), [3, 9, 19]);
      expect(
        events.every((hit) => hit.confidence == Confidence.syntactic),
        isTrue,
      );

      final booth = flagSoupHits('lib/booth_state.dart', '''
enum BoothMode { idle, live, error }

class BoothState extends ChangeNotifier {
  BoothMode _mode = BoothMode.idle;
  String? _statusMessage;
}
''');
      expect(booth, hasLength(1));
      expect(booth.single.line, 4);
      expect(booth.single.evidence, contains('_mode'));
      expect(booth.single.evidence, contains('_statusMessage'));

      final scripture = flagSoupHits('lib/scripture_block_view.dart', '''
class _ScriptureBlockViewState extends State<ScriptureBlockView> {
  bool _resolved = false;
  ScripturePassage? _passage;
}
''');
      expect(scripture, hasLength(1));
      expect(scripture.single.line, 2);
      expect(scripture.single.evidence, contains('_resolved'));
      expect(scripture.single.evidence, contains('_passage'));
    });

    test('catches missed state-bag classes from jesus-football and rivet', () {
      final mediaLibrary = flagSoupHits('lib/media_library_dialog.dart', '''
class _StudioMediaLibraryDialogState extends State<StudioMediaLibraryDialog> {
  bool _loading = true;
  String? _error;
  List<StudioMediaAsset> _assets = const [];
}
''');
      expect(mediaLibrary.map((hit) => hit.line), [2]);
      expect(mediaLibrary.single.evidence, contains('_loading'));

      final planEditor = flagSoupHits('lib/cms_studio_module.dart', '''
class _CmsPlanEditorPageState extends State<_CmsPlanEditorPage> {
  bool _busy = false;
  String? _feedback;
  bool _feedbackIsError = false;
}
''');
      expect(planEditor.map((hit) => hit.line), [2, 4]);
      expect(planEditor.first.evidence, contains('_busy'));
      expect(planEditor.last.evidence, contains('_feedbackIsError'));

      final taggingPanel = flagSoupHits(
        'lib/control_center_components.dart',
        '''
class _DeliberateTaggingPanelState extends State<DeliberateTaggingPanel> {
  int? _snapStartMs;
  int? _wallStartMs;
  int _elapsedMs = 0;
  Timer? _spanTimer;
  bool _isSavingSpan = false;
  String? _spanStatusMessage;
  bool _spanStatusIsError = false;
}
''',
      );
      expect(taggingPanel.map((hit) => hit.line), [6, 8]);
      expect(taggingPanel.first.evidence, contains('_isSavingSpan'));
      expect(taggingPanel.last.evidence, contains('_spanStatusIsError'));

      final homography = flagSoupHits('lib/edge_fleet_sheet_view.dart', '''
class _HomographyCalibrationDialogState extends State<_HomographyCalibrationDialog> {
  late final TextEditingController _matrixController;
  String? _validationError;
  bool _submitting = false;
}
''');
      expect(homography.map((hit) => hit.line), [4]);
      expect(homography.single.evidence, contains('_submitting'));
    });

    test('skips sealed classes, sealed subtypes, widget params, functions, comments, strings, test paths, and isolated loaded', () {
      const cleanSource = r'''
// bool _loading = true;
/* bool isLoading = true; */
const hint = 'bool _submitting = false;';

sealed class SyncState {
  const SyncState({this.isLoading = false, this.error});
  final bool isLoading;
  final String? error;
}

final class SyncReady extends SyncState {
  const SyncReady({this.refreshing = false, this.notice});
  final bool refreshing;
  final String? notice;
}

class SubmitButton extends StatelessWidget {
  const SubmitButton({super.key, required this.busy, this.error});
  final bool busy;
  final String? error;
}

class FilterChipView extends StatefulWidget {
  const FilterChipView({super.key, required bool busy}) : _busy = busy;
  final bool _busy;
}

class CacheEntry {
  bool loaded = false;
}

class DebouncedHolder {
  bool ready = false;
  Timer? timer;
}

class MotionBackdropState {
  Ticker? _ticker;
  double _phase = 0.35;
}

class AppSession {
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
  final String? casDirectoryPath = null;
}

sealed class VideoSurfacePhase {
  const VideoSurfacePhase();
}

final class VideoSurfaceLoading extends VideoSurfacePhase {
  const VideoSurfaceLoading();
}

class VideoSurfaceState {
  VideoSurfacePhase _phase = const VideoSurfaceLoading();
  bool? _lastAnimate;
}

class LanDeviceRecord {
  DeviceMode assignedMode = DeviceMode.dark;
  WebSocket? socket;
}

class StoreWriter {
  Timer? _flushTimer;
  bool _dirty = false;
  Future<void>? _writeChain;
  Future<void>? _inFlightOpen;
}

void helper({bool isLoading = false, bool busy = false}) {
  final _submitting = false;
  if (_submitting || isLoading || busy) return;
}
''';
      expect(flagSoupHits('lib/clean.dart', cleanSource), isEmpty);

      const badSource = '''
class _DialogState extends State<Dialog> {
  bool _loading = true;
  String? _error;
}
''';
      for (final testPath in [
        'test/dialog_test.dart',
        'integration_test/dialog_test.dart',
        'apps/rivet_app/test/dialog_test.dart',
      ]) {
        expect(flagSoupHits(testPath, badSource), isEmpty, reason: testPath);
      }
    });

    test(
      'honors // ignore: bullseye_plugin/state_flag_soup in mapDirectory',
      () {
        final root = Directory.systemTemp.createTempSync(
          'bullseye-flag-soup-ignore',
        );
        addTearDown(() => root.deleteSync(recursive: true));
        Directory('${root.path}/lib').createSync();
        File('${root.path}/lib/a.dart').writeAsStringSync('''
class _DialogState extends State<Dialog> {
  // ignore: bullseye_plugin/state_flag_soup
  bool _loading = true;
  bool _submitting = false;
}
''');
        final hits = mapDirectory(root).graph.hits
            .where((hit) => hit.rule == 'state.flag_soup')
            .toList();
        expect(hits.map((hit) => '${hit.file}:${hit.line}'), ['lib/a.dart:4']);
      },
    );

    test(
      'skips cross-file sealed field types and sealed subtypes in mapDirectory',
      () {
        final root = Directory.systemTemp.createTempSync(
          'bullseye-flag-soup-xfile',
        );
        addTearDown(() => root.deleteSync(recursive: true));
        Directory('${root.path}/lib').createSync();
        File('${root.path}/lib/modes.dart').writeAsStringSync('''
sealed class BoothMode {
  const BoothMode();
}
''');
        File('${root.path}/lib/booth_state.dart').writeAsStringSync('''
import 'modes.dart';

class BoothState {
  BoothMode _mode = const BoothIdle();
  String? _lastMessage;
}

final class BoothIdle extends BoothMode {
  const BoothIdle();
  final bool ready = false;
  final String? note = null;
}
''');
        final hits = mapDirectory(root).graph.hits
            .where((hit) => hit.rule == 'state.flag_soup')
            .toList();
        expect(hits, isEmpty);
      },
    );
  });
}
