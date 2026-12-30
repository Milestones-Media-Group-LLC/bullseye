import 'dart:io';

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/error.dart' show DiagnosticSeverity, LintCode;
import 'package:analyzer/source/line_info.dart';
import 'package:bullseye_cli/bullseye_cli.dart';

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
///
/// When [unit] and [lineInfo] are supplied (analyzer path), the existing AST is
/// reused. Standalone callers omit them and fall back to [parseDart].
List<BullseyeDiagnostic> findingsFor(
  String path,
  String source, {
  CompilationUnit? unit,
  LineInfo? lineInfo,
}) {
  final key = '$path\x00$source${unit != null ? '\x01unit' : ''}';
  if (_cachedKey == key && _cachedFindings != null) return _cachedFindings!;
  if (path.contains('.dart_tool') || path.endsWith('.g.dart')) {
    return _cachedFindings = _remember(key, const []);
  }
  final file = (unit != null && lineInfo != null)
      ? parseFromUnit(
          path: path,
          source: source,
          unit: unit,
          lineInfo: lineInfo,
        )
      : parseDart(path, source);
  // Same package scoping as the workspace scan. A fresh lookup each time,
  // so a pubspec edit takes effect without restarting the analysis server.
  if (File(path).isAbsolute) {
    file.dependencies = PackageDependencies().forFile(path);
  }
  final hits = <Hit>[
    for (final plugin in [languagePlugin, ...bullseyePlugins])
      if (plugin.appliesTo(file)) ...plugin.scan(file),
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

/// File-scoped codes only. `bullseye.yaml` severity is not copied onto these
/// codes: the analyzer uses the static severity, and `analysis_options.yaml`
/// is what can raise or hide a code after this plugin reports it.
List<LintCode> get bullseyeCodes => [
  for (final rule in bullseyeRuleRegistry.forScope(RuleScope.file))
    codeFor(rule.id)!,
];

/// One explicit failure when `bullseye.yaml` (or legacy `bullseye.json`) cannot be applied. Not a domain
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

/// Applies the shared file-scope policy.
///
/// [applied] with no `bullseye.json` is an empty policy, not a failure.
/// [unavailable] means there is no trusted root, or the file is outside it.
/// [invalid] keeps the catalog findings. The only read is [PolicySnapshot.read],
/// which rejects linked roots, linked directories, and linked policy files.
/// There is no second read for a cache stamp. A later call sees rewritten bytes.
NativeFileReport nativeReport(
  String path,
  String source, {
  Directory? root,
  String? relativePath,
  CompilationUnit? unit,
  LineInfo? lineInfo,
}) {
  if (root != null && relativePath != null) {
    // Same file filter as the CLI/MCP workspace scan, so surfaces agree.
    try {
      if (!WorkspaceFileFilter.load(root).includesFile(relativePath)) {
        return const NativeFileReport([], state: NativePolicyState.applied);
      }
    } on FormatException catch (error) {
      return _invalidFilter(path, source, unit, lineInfo, error.message);
    } on FileSystemException catch (error) {
      return _invalidFilter(path, source, unit, lineInfo, error.message);
    }
  }
  final known = _known(path, source, unit, lineInfo);
  if (root == null || relativePath == null) {
    return NativeFileReport(
      known,
      state: NativePolicyState.unavailable,
      policyError: 'No trusted policy root for this file',
    );
  }
  return _applyPolicy(known, root, relativePath);
}

List<BullseyeDiagnostic> _known(
  String path,
  String source,
  CompilationUnit? unit,
  LineInfo? lineInfo,
) => [
  for (final finding in findingsFor(
    path,
    source,
    unit: unit,
    lineInfo: lineInfo,
  ))
    if (codeFor(finding.rule) != null) finding,
];

/// An unreadable ignore file keeps the catalog findings and says so.
NativeFileReport _invalidFilter(
  String path,
  String source,
  CompilationUnit? unit,
  LineInfo? lineInfo,
  String message,
) => NativeFileReport(
  _known(path, source, unit, lineInfo),
  state: NativePolicyState.invalid,
  policyError: message,
);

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
