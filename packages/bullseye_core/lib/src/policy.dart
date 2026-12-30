import 'dart:io';

import 'analysis_contract.dart';
import 'config_file.dart';
import 'model.dart';
import 'rule_registry.dart';

/// Reporting state is separate from raw evidence and classification.
sealed class PolicyDisposition {
  const PolicyDisposition();
}

final class ReportEligible extends PolicyDisposition {
  const ReportEligible(this.severity);
  final Severity severity;
}

final class ReportSuppressed extends PolicyDisposition {
  const ReportSuppressed(this.ruleId);
  final String ruleId;
}

final class ReportUnavailable extends PolicyDisposition {
  const ReportUnavailable(this.reason);
  final String reason;
}

final class PolicyDecision<T> {
  const PolicyDecision(this.raw, this.disposition);
  final T raw;
  final PolicyDisposition disposition;
}

/// Unknown keys fail closed; unknown rule IDs remain valid for other plugins.
class RulePolicy {
  const RulePolicy({this.disabled = const {}, this.severity = const {}});
  final Set<String> disabled;
  final Map<String, Severity> severity;

  factory RulePolicy.read(Directory root) {
    if (FileSystemEntity.typeSync(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Policy root must be a real directory');
    }
    return RulePolicy._readDirectory(root, isRoot: true);
  }

  /// Workspace-scan keys (`exclude`, `useGitignore`) are read by
  /// WorkspaceFileFilter and are only valid in the root configuration.
  static const _scanKeys = {'exclude', 'useGitignore'};

  static RulePolicy _readDirectory(Directory root, {bool isRoot = false}) {
    final decoded = readConfigMap(root.path);
    if (decoded == null) return const RulePolicy();
    if (decoded.keys.any(
      (k) =>
          k != 'disabledRules' &&
          k != 'severity' &&
          !(isRoot && _scanKeys.contains(k)),
    )) {
      throw const FormatException('Invalid Bullseye policy');
    }
    final disabled = decoded['disabledRules'] ?? const [];
    final severity = decoded['severity'] ?? const {};
    if (disabled is! List ||
        disabled.any((v) => v is! String) ||
        severity is! Map ||
        severity.entries.any(
          (e) =>
              e.key is! String ||
              !Severity.values.any((v) => v.name == e.value),
        )) {
      throw const FormatException('Invalid rule policy values');
    }
    return RulePolicy(
      disabled: Set.unmodifiable(Set<String>.from(disabled)),
      severity: Map.unmodifiable({
        for (final e in severity.entries)
          e.key as String: Severity.values.byName(e.value as String),
      }),
    );
  }

  /// Descendants add suppressions and override individual severity keys.
  /// The legacy configuration has no explicit re-enable operation.
  RulePolicy inherit(RulePolicy child) => RulePolicy(
    disabled: Set.unmodifiable({...disabled, ...child.disabled}),
    severity: Map.unmodifiable({...severity, ...child.severity}),
  );

  List<String> unknownRuleIds(RuleRegistry registry) => ({
    ...disabled,
    ...severity.keys,
  }.where((id) => registry.find(id) == null).toList()..sort());

  PolicyDisposition disposition(
    String ruleId,
    Severity defaultSeverity, {
    required RuleScope ruleScope,
    required RuleScope contextScope,
  }) {
    if (contextScope == RuleScope.file && ruleScope == RuleScope.workspace) {
      return const ReportUnavailable('Workspace context required');
    }
    if (disabled.contains(ruleId)) return ReportSuppressed(ruleId);
    return ReportEligible(severity[ruleId] ?? defaultSeverity);
  }

  PolicyDecision<Finding> evaluateFinding(
    Finding finding, {
    required RuleScope contextScope,
  }) => PolicyDecision(
    finding,
    disposition(
      finding.rule.id,
      finding.rule.defaultSeverity,
      ruleScope: finding.rule.scope,
      contextScope: contextScope,
    ),
  );

  PolicyDecision<Hit> evaluateHit(
    Hit hit, {
    RuleRegistry? registry,
    RuleScope contextScope = RuleScope.workspace,
  }) {
    final definition = registry?.find(hit.rule);
    if (contextScope == RuleScope.file && definition == null) {
      return PolicyDecision(
        hit,
        const ReportUnavailable('Rule scope is not registered'),
      );
    }
    return PolicyDecision(
      hit,
      disposition(
        hit.rule,
        hit.severity,
        ruleScope: definition?.scope ?? RuleScope.workspace,
        contextScope: contextScope,
      ),
    );
  }

  /// Legacy API retains original ordering and JSON shape.
  List<Hit> apply(Iterable<Hit> hits) =>
      projectHits(hits.map((hit) => evaluateHit(hit)));
}

/// Compatibility projection. Suppressed/unavailable findings are not reported.
List<Hit> projectHits(Iterable<PolicyDecision<Hit>> decisions) => [
  for (final decision in decisions)
    if (decision.disposition case ReportEligible(:final severity))
      Hit(
        group: decision.raw.group,
        rule: decision.raw.rule,
        file: decision.raw.file,
        line: decision.raw.line,
        fix: decision.raw.fix,
        severity: severity,
        confidence: decision.raw.confidence,
        evidence: decision.raw.evidence,
      ),
];

/// Immutable request-local lookup, bounded by the explicitly authorized root.
/// Paths are normalized relative file names, directories ending in /, or ".".
/// Source files are not opened here.
final class PolicySnapshot {
  PolicySnapshot._(Map<String, RulePolicy> policies, this.rootPolicy)
    : _policies = Map.unmodifiable(policies);

  final Map<String, RulePolicy> _policies;
  final RulePolicy rootPolicy;

  factory PolicySnapshot.read(
    Directory root, {
    required Iterable<String> paths,
  }) {
    if (FileSystemEntity.typeSync(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Policy root must be a real directory');
    }
    final canonical = Directory(root.resolveSymbolicLinksSync());
    final requested = paths.toSet().toList()..sort();
    for (final path in requested) {
      _directoryParts(path);
    }
    final rootPolicy = RulePolicy._readDirectory(canonical, isRoot: true);
    final directories = <String, RulePolicy>{'': rootPolicy};
    final policies = <String, RulePolicy>{};
    for (final path in requested) {
      var key = '';
      var dir = canonical;
      var effective = rootPolicy;
      for (final part in _directoryParts(path)) {
        key = key.isEmpty ? part : '$key/$part';
        dir = Directory('${dir.path}/$part');
        final kind = FileSystemEntity.typeSync(dir.path, followLinks: false);
        if (kind != FileSystemEntityType.directory) {
          throw const FileSystemException('Unsafe or missing policy directory');
        }
        effective = directories.putIfAbsent(
          key,
          () => effective.inherit(RulePolicy._readDirectory(dir)),
        );
      }
      policies[path] = effective;
    }
    return PolicySnapshot._(policies, rootPolicy);
  }

  RulePolicy forPath(String path) => path == '.'
      ? rootPolicy
      : _policies[path] ??
            (throw ArgumentError.value(
              path,
              'path',
              'Path not included in policy snapshot',
            ));

  List<String> unknownRuleIds(RuleRegistry registry) => ({
    for (final policy in [rootPolicy, ..._policies.values])
      ...policy.unknownRuleIds(registry),
  }.toList()..sort());

  static List<String> _directoryParts(String path) {
    if (path == '.') return const [];
    final directory = path.endsWith('/');
    final normalized = directory ? path.substring(0, path.length - 1) : path;
    final parts = normalized.split('/');
    if (normalized.contains('\\') ||
        normalized.contains(':') ||
        normalized.contains('\u0000') ||
        parts.any((p) => p.isEmpty || p == '.' || p == '..')) {
      throw ArgumentError.value(path, 'path', 'Expected root-relative path');
    }
    return directory ? parts : parts.sublist(0, parts.length - 1);
  }
}
