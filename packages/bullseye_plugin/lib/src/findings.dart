import 'package:analyzer/error/error.dart' show DiagnosticSeverity, LintCode;
import 'package:bullseye/bullseye.dart';

/// One Bullseye hit, located so the analysis server can highlight it.
class BullseyeDiagnostic {
  const BullseyeDiagnostic({
    required this.rule,
    required this.offset,
    required this.length,
    required this.fix,
  });

  final String rule;
  final int offset;
  final int length;
  final String fix;
}

/// File-level rules from the domain plugins. Workspace rules, such as
/// `melos.flutter_import_in_dart_package`, are not here. They need every
/// member pubspec, which `bullseye_map` has and a single compilation unit does not.
List<BullseyeDiagnostic> findingsFor(String path, String source) {
  final key = '$path\x00$source';
  if (_cachedKey == key && _cachedFindings != null) return _cachedFindings!;
  if (path.contains('.dart_tool') || path.endsWith('.g.dart')) {
    return _cachedFindings = _remember(key, const []);
  }
  final file = parseDart(path, source);
  final hits = <Hit>[
    for (final plugin in [languagePlugin, ...bullseyePlugins])
      ...plugin.scan(file),
  ];
  final lines = source.split('\n');
  return _remember(key, [
    for (final hit in hits)
      if (hit.line >= 1 && hit.line <= lines.length)
        BullseyeDiagnostic(
          rule: hit.rule,
          offset: _offset(source, hit.line, lines[hit.line - 1]),
          length: _length(lines[hit.line - 1]),
          fix: hit.fix,
        ),
  ]);
}

String? _cachedKey;
List<BullseyeDiagnostic>? _cachedFindings;

List<BullseyeDiagnostic> _remember(String key, List<BullseyeDiagnostic> found) {
  _cachedKey = key;
  return _cachedFindings = found;
}

int _offset(String source, int line, String text) {
  var current = 1;
  var offset = 0;
  while (current < line && offset < source.length) {
    if (source.codeUnitAt(offset) == 10) current++;
    offset++;
  }
  final column = text.indexOf(RegExp(r'\S'));
  return offset + (column < 0 ? 0 : column);
}

int _length(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? 1 : trimmed.length;
}

/// Analyzer diagnostic names are snake_case. Bullseye rule ids keep their dots
/// in the message so an agent can match the skill.
LintCode codeFor(String rule) => _codes[rule] ?? _fallback;

const _fallback = LintCode(
  'bullseye',
  'Bullseye {0}',
  severity: DiagnosticSeverity.WARNING,
);

final _codes = <String, LintCode>{
  for (final rule in _ruleIds) rule: _code(rule),
};

LintCode _code(String rule) {
  final name = rule.replaceAll('.', '_');
  return LintCode(
    name,
    'Bullseye $rule. {0}',
    severity: DiagnosticSeverity.WARNING,
  );
}

const _ruleIds = [
  'state.flag_soup',
  'logic.empty_catch',
  'logic.print',
  'logic.fake_delay',
  'state.legacy_bloc',
  'state.bloc.multi',
  'state.bloc.yield',
  'state.bloc_stale_emit',
  'state.bloc.equatable_flags',
  'state.app_god',
  'state.provider.listen',
  'state.provider.mutate',
  'ux.cupertino.spinner',
  'ux.cupertino.system_color',
  'ux.cupertino.mixed_buttons',
  'state.async_value_and_union',
  'state.riverpod.state_provider',
  'state.riverpod.watch_in_callback',
  'state.riverpod.family_without_autodispose',
  'state.riverpod.hooks_state',
  'state.riverpod.read_in_build',
  'state.riverpod.god_notifier',
  'state.future_builder',
  'state.controller_in_build',
  'ux.screenutil',
  'ux.shrink_wrap',
  'ux.greeting',
  'ux.exception_string',
  'ux.media_query_size',
  'ux.emoji_icon',
  'logic.await_setstate_without_mounted',
  'state.double_owner',
  'ux.purple_seed',
  'ux.fullscreen_spinner',
  'ux.heavy_type',
  'ux.template_font',
  'ux.glass',
  'ux.material.card_elevation',
  'state.obs_field',
  'state.get_put_in_build',
  'state.getx.snackbar',
  'state.getx.context',
  'state.getx.permanent',
  'state.getx.obx_wide',
];

List<LintCode> get bullseyeCodes => [
  for (final rule in _ruleIds) codeFor(rule),
  _fallback,
];
