// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = RiverpodPlugin();

class RiverpodPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_async_value_and_union,
    _state_riverpod_state_provider,
    _state_riverpod_watch_in_callback,
    _state_riverpod_family_without_autodispose,
    _state_riverpod_hooks_state,
    _state_riverpod_read_in_build,
    _state_riverpod_god_notifier,
  ];

  const RiverpodPlugin()
    : super(
        id: 'riverpod',
        advice: 'Notifier of the sealed union, ConsumerWidget view',
      );

  @override
  Set<String> get packages => const {
    'riverpod',
    'flutter_riverpod',
    'hooks_riverpod',
  };

  @override
  String? stackOf(String pubspec) {
    if (pubspec.contains('flutter_riverpod') ||
        pubspec.contains('hooks_riverpod') ||
        pubspec.contains('\nriverpod:')) {
      return id;
    }
    return null;
  }

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name == 'ChangeNotifier') return null;
    if (name == 'ConsumerWidget' ||
        name == 'ConsumerStatefulWidget' ||
        name == 'HookConsumerWidget') {
      return id;
    }
    if (name.contains('Notifier')) return id;
    return null;
  }

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'flutter_riverpod') || imports(file, 'hooks_riverpod')) {
      owners.add('imports riverpod');
    }
  }

  @override
  List<Hit> scan(ParsedFile file) {
    // AsyncValue is Riverpod's own union. It is a second state machine only
    // beside another union: one declared here, or one it wraps.
    final declaresUnion = file.types.any((type) => type.isSealed);
    final hits = scanLines(file, [
      LineRule(
        group: _state_async_value_and_union.category,
        rule: _state_async_value_and_union.id,
        pattern: declaresUnion
            ? r'\bAsyncValue\s*<'
            : r'\bAsyncValue\s*<\s*\w*(?:State|Status)\s*>',
        fix: _state_async_value_and_union.remediation,
      ),
      LineRule(
        group: _state_riverpod_state_provider.category,
        rule: _state_riverpod_state_provider.id,
        pattern: r'\b(StateProvider|StateNotifierProvider)\b',
        fix: _state_riverpod_state_provider.remediation,
      ),
      LineRule(
        group: _state_riverpod_watch_in_callback.category,
        rule: _state_riverpod_watch_in_callback.id,
        pattern: r'\bref\.watch\([^)]*\).*\b(onPressed|onTap|onRefresh)\b|\b(onPressed|onTap|onRefresh)\b.*\bref\.watch\(',
        fix: _state_riverpod_watch_in_callback.remediation,
      ),
      LineRule(
        group: _state_riverpod_family_without_autodispose.category,
        rule: _state_riverpod_family_without_autodispose.id,
        pattern: r'(Provider|NotifierProvider)\.family\b',
        fix: _state_riverpod_family_without_autodispose.remediation,
      ),
      LineRule(
        group: _state_riverpod_hooks_state.category,
        rule: _state_riverpod_hooks_state.id,
        pattern: r'\buseState\s*<',
        fix: _state_riverpod_hooks_state.remediation,
      ),
    ]);
    hits.removeWhere(
      (hit) =>
          hit.rule == _state_riverpod_family_without_autodispose.id &&
          _line(file, hit.line).contains('autoDispose'),
    );
    for (final span in file.buildSpans) {
      final body = _span(file, span);
      if (body.contains('ref.read(') && !body.contains('.notifier')) {
        hits.add(
          Hit(
            group: _state_riverpod_read_in_build.category,
            rule: _state_riverpod_read_in_build.id,
            file: file.path,
            line: span.startLine,
            fix: _state_riverpod_read_in_build.remediation,
          ),
        );
        break;
      }
    }
    if (RegExp(r'\bclass\s+App(Notifier|Controller)\b').hasMatch(file.code)) {
      hits.add(
        Hit(
          group: _state_riverpod_god_notifier.category,
          rule: _state_riverpod_god_notifier.id,
          file: file.path,
          line: 1,
          fix: _state_riverpod_god_notifier.remediation,
        ),
      );
    }
    return hits;
  }
}

String _line(ParsedFile file, int line) {
  final lines = file.code.split('\n');
  if (line < 1 || line > lines.length) return '';
  return lines[line - 1];
}

String _span(ParsedFile file, Span span) {
  final lines = file.code.split('\n');
  final end = span.endLine > lines.length ? lines.length : span.endLine;
  return lines.sublist(span.startLine - 1, end).join('\n');
}

final _state_async_value_and_union = RuleDefinition(
  id: 'state.async_value_and_union',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Do not wrap a union that already has loading and failed in AsyncValue. Pick the union.',
);

final _state_riverpod_state_provider = RuleDefinition(
  id: 'state.riverpod.state_provider',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'A Notifier holds the sealed union. StateProvider is a single value, which becomes flag soup.',
);

final _state_riverpod_watch_in_callback = RuleDefinition(
  id: 'state.riverpod.watch_in_callback',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation:
      'ref.watch in build. ref.read of the notifier inside the callback.',
);

final _state_riverpod_family_without_autodispose = RuleDefinition(
  id: 'state.riverpod.family_without_autodispose',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Family providers for a screen id are autoDispose, unless a documented cache must outlive the screen.',
);

final _state_riverpod_hooks_state = RuleDefinition(
  id: 'state.riverpod.hooks_state',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation:
      'useState is local widget state. The screen mode stays in the Notifier.',
);

final _state_riverpod_read_in_build = RuleDefinition(
  id: 'state.riverpod.read_in_build',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'ref.watch the union in build. ref.read is for the notifier, inside a callback.',
);

final _state_riverpod_god_notifier = RuleDefinition(
  id: 'state.riverpod.god_notifier',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One notifier per screen. An app notifier is the god object.',
);
