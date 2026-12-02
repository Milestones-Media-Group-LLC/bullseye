import 'dart:io';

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
///
/// Unknown ids return null. They are not reported as the old `bullseye` code.
LintCode? codeFor(String rule) => _codes[rule];

final _codes = <String, LintCode>{
  for (final rule in bullseyeRuleRegistry.forScope(RuleScope.file))
    rule.id: _code(rule),
};

LintCode _code(RuleDefinition rule) => LintCode(
  rule.diagnosticName,
  'Bullseye ${rule.id}. {0}',
  severity: DiagnosticSeverity.WARNING,
);

/// File-scoped codes only. `bullseye.json` severity is not copied onto these
/// codes: the analyzer uses the static severity, and `analysis_options.yaml`
/// is what can raise or hide a code after this plugin reports it.
List<LintCode> get bullseyeCodes => [
  for (final rule in bullseyeRuleRegistry.forScope(RuleScope.file))
    codeFor(rule.id)!,
];

/// One explicit failure when `bullseye.json` cannot be applied. Not a domain
/// rule, and not a stand-in for an unknown rule id.
const policyFailureCode = LintCode(
  'bullseye_policy',
  'Bullseye policy was not applied. {0}',
  severity: DiagnosticSeverity.WARNING,
);

enum NativePolicyState { applied, unavailable, invalid }

class NativeFileReport {
  const NativeFileReport(
    this.findings, {
    required this.state,
    this.policyError,
  });

  final List<BullseyeDiagnostic> findings;
  final NativePolicyState state;
  final String? policyError;
}

String? _cachedReportKey;
NativeFileReport? _cachedReport;

/// Applies the shared file-scope policy.
///
/// [applied] with no `bullseye.json` is an empty policy, not a failure.
/// [unavailable] means there is no trusted root, or the file is outside it.
/// Nothing outside [root] is opened. [invalid] keeps the catalog findings.
///
/// The parsed report is reused when the source and the policy bytes match.
/// Building that stamp still reads each `bullseye.json` on the path. The rule
/// API has no shared per-unit context, so BE-302 tracks reading them once.
NativeFileReport nativeReport(
  String path,
  String source, {
  Directory? root,
  String? relativePath,
}) {
  final known = [
    for (final finding in findingsFor(path, source))
      if (codeFor(finding.rule) != null) finding,
  ];
  if (root == null || relativePath == null) {
    return NativeFileReport(
      known,
      state: NativePolicyState.unavailable,
      policyError: 'No trusted policy root for this file',
    );
  }
  final stamp = _policyStamp(root, relativePath);
  final key = '$path\x00$source\x00${root.path}\x00$relativePath\x00$stamp';
  if (_cachedReportKey == key && _cachedReport != null) return _cachedReport!;
  final report = _applyPolicy(known, root, relativePath);
  _cachedReportKey = key;
  return _cachedReport = report;
}

NativeFileReport _applyPolicy(
  List<BullseyeDiagnostic> known,
  Directory root,
  String relativePath,
) {
  try {
    final policy = PolicySnapshot.read(
      root,
      paths: [relativePath],
    ).forPath(relativePath);
    final kept = <BullseyeDiagnostic>[];
    for (final finding in known) {
      final definition = bullseyeRuleRegistry.require(finding.rule);
      final disposition = policy.disposition(
        finding.rule,
        definition.defaultSeverity,
        ruleScope: definition.scope,
        contextScope: RuleScope.file,
      );
      if (disposition is ReportEligible) kept.add(finding);
    }
    return NativeFileReport(kept, state: NativePolicyState.applied);
  } on FormatException catch (error) {
    return NativeFileReport(
      known,
      state: NativePolicyState.invalid,
      policyError: error.message,
    );
  } on FileSystemException catch (error) {
    return NativeFileReport(
      known,
      state: NativePolicyState.invalid,
      policyError: error.message,
    );
  } on ArgumentError catch (error) {
    return NativeFileReport(
      known,
      state: NativePolicyState.invalid,
      policyError: '$error',
    );
  }
}

/// Bytes of `bullseye.json` at [root] and along [relativePath]'s directories.
/// Ancestors of [root] are not read.
String _policyStamp(Directory root, String relativePath) {
  final buffer = StringBuffer();
  void add(String directory) {
    final file = File('$directory${Platform.pathSeparator}bullseye.json');
    buffer
      ..write(file.existsSync() ? file.readAsStringSync() : '')
      ..write('\x00');
  }

  add(root.path);
  final parts = relativePath.split('/');
  if (parts.isEmpty) return buffer.toString();
  final directories = parts.last.contains('.') || !relativePath.endsWith('/')
      ? parts.sublist(0, parts.length - 1)
      : parts;
  var directory = root.path;
  for (final part in directories) {
    if (part.isEmpty || part == '.' || part == '..') break;
    directory = '$directory${Platform.pathSeparator}$part';
    add(directory);
  }
  return buffer.toString();
}
