import 'dart:convert';
import 'dart:io';

import 'model.dart';

/// Workspace-owned policy. Rule IDs are stable; unknown keys fail closed.
class RulePolicy {
  const RulePolicy({this.disabled = const {}, this.severity = const {}});

  final Set<String> disabled;
  final Map<String, Severity> severity;

  factory RulePolicy.read(Directory root) {
    final path = '${root.path}/bullseye.json';
    final kind = FileSystemEntity.typeSync(path, followLinks: false);
    if (kind == FileSystemEntityType.notFound) return const RulePolicy();
    if (kind != FileSystemEntityType.file) {
      throw const FormatException('bullseye.json must be a regular file');
    }
    final decoded = jsonDecode(File(path).readAsStringSync());
    if (decoded is! Map || decoded.keys.any((k) => k != 'disabledRules' && k != 'severity')) {
      throw const FormatException('Invalid Bullseye policy');
    }
    final disabled = decoded['disabledRules'] ?? const [];
    final severity = decoded['severity'] ?? const {};
    if (disabled is! List || disabled.any((v) => v is! String) ||
        severity is! Map || severity.entries.any((e) => e.key is! String ||
          !Severity.values.any((v) => v.name == e.value))) {
      throw const FormatException('Invalid rule policy values');
    }
    return RulePolicy(
      disabled: Set<String>.from(disabled),
      severity: {for (final e in severity.entries) e.key as String: Severity.values.byName(e.value as String)},
    );
  }

  List<Hit> apply(Iterable<Hit> hits) => [
    for (final hit in hits)
      if (!disabled.contains(hit.rule))
        Hit(group: hit.group, rule: hit.rule, file: hit.file, line: hit.line,
            fix: hit.fix, severity: severity[hit.rule] ?? hit.severity,
            confidence: hit.confidence, evidence: hit.evidence),
  ];
}
