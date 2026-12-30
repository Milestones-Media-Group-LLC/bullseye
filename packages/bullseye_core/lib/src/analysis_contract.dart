import 'model.dart';

enum RuleClassification {
  correctness,
  architecturePolicy,
  probableAntiPattern,
  styleAdvisory,
}

enum RuleScope { file, workspace }

enum EvidenceCapability { pattern, syntax, semantic, graph, policy }

/// Stable identity and declared requirements; not a claim of evaluated evidence.
final class RuleDefinition {
  RuleDefinition({
    required this.id,
    required this.category,
    required this.classification,
    required this.scope,
    required this.defaultSeverity,
    required this.requiredCapability,
    required this.remediation,
  }) {
    if (!RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$').hasMatch(id)) {
      throw ArgumentError.value(id, 'id', 'Expected a stable dotted rule ID');
    }
  }

  final String id;
  final String category;
  final RuleClassification classification;
  final RuleScope scope;
  final Severity defaultSeverity;
  final EvidenceCapability requiredCapability;
  final String remediation;

  String get diagnosticName => id.replaceAll('.', '_');
}

String _relativePath(String path) {
  if (path.isEmpty ||
      path.contains('\\') ||
      path.contains(':') ||
      path.contains('\u0000') ||
      path
          .split('/')
          .any((part) => part.isEmpty || part == '.' || part == '..')) {
    throw ArgumentError.value(
      path,
      'path',
      'Expected normalized workspace-relative path',
    );
  }
  return path;
}

/// Zero-based UTF-16 code-unit offsets; line and column projections are one-based.
final class SourceSpan {
  SourceSpan({required String path, required this.offset, required this.length})
    : path = _relativePath(path) {
    if (offset < 0 || length < 0) {
      throw ArgumentError('Source offsets and lengths must be nonnegative');
    }
  }

  final String path;
  final int offset;
  final int length;
  int get end => offset + length;

  ({int line, int column}) locate(String source) {
    if (end > source.length) {
      throw RangeError.range(end, 0, source.length, 'end');
    }
    var line = 1;
    var column = 1;
    for (var i = 0; i < offset; i++) {
      final unit = source.codeUnitAt(i);
      if (unit == 13) {
        line++;
        column = 1;
      } else if (unit == 10) {
        if (i == 0 || source.codeUnitAt(i - 1) != 13) line++;
        column = 1;
      } else {
        column++;
      }
    }
    return (line: line, column: column);
  }
}

/// Source location is optional: workspace evidence does not need a file or span.
sealed class Evidence {
  const Evidence(this.description, {this.span});
  final String description;
  final SourceSpan? span;
  EvidenceCapability get capability;
}

final class PatternEvidence extends Evidence {
  const PatternEvidence(super.description, {super.span});
  @override
  EvidenceCapability get capability => EvidenceCapability.pattern;
}

final class SyntaxEvidence extends Evidence {
  const SyntaxEvidence(super.description, {super.span});
  @override
  EvidenceCapability get capability => EvidenceCapability.syntax;
}

/// Identity must come from an actual resolved element, not a textual name match.
final class SemanticEvidence extends Evidence {
  const SemanticEvidence(
    super.description, {
    required this.libraryUri,
    required this.symbolId,
    required SourceSpan super.span,
  });

  final Uri libraryUri;
  final String symbolId;
  @override
  EvidenceCapability get capability => EvidenceCapability.semantic;
}

final class GraphEvidence extends Evidence {
  GraphEvidence(
    super.description, {
    required Iterable<String> nodeIds,
    super.span,
  }) : nodeIds = List.unmodifiable(nodeIds);
  final List<String> nodeIds;
  @override
  EvidenceCapability get capability => EvidenceCapability.graph;
}

final class PolicyEvidence extends Evidence {
  const PolicyEvidence(
    super.description, {
    required this.constraintId,
    super.span,
  });
  final String constraintId;
  @override
  EvidenceCapability get capability => EvidenceCapability.policy;
}

/// A raw finding is immutable. Effective severity/suppression is a projection.
/// Identity is local to the analysis snapshot, not stable across edits.
final class Finding {
  Finding({
    required this.id,
    required this.rule,
    required this.observation,
    required Iterable<Evidence> evidence,
    this.inference,
  }) : evidence = List.unmodifiable(evidence) {
    if (id.isEmpty || observation.isEmpty || this.evidence.isEmpty) {
      throw ArgumentError('A finding needs identity, observation and evidence');
    }
    if (!this.evidence.any(
      (item) => item.capability == rule.requiredCapability,
    )) {
      throw ArgumentError('Finding lacks the required evidence capability');
    }
  }

  final String id;
  final RuleDefinition rule;
  final String observation;
  final String? inference;
  final List<Evidence> evidence;
}

/// Availability and completeness are explicit rather than Boolean combinations.
sealed class AnalysisOutcome<T> {
  const AnalysisOutcome();
}

final class AnalysisComplete<T> extends AnalysisOutcome<T> {
  const AnalysisComplete(this.value);
  final T value;
}

final class AnalysisPartial<T> extends AnalysisOutcome<T> {
  AnalysisPartial(this.value, Iterable<String> limitations)
    : limitations = List.unmodifiable(limitations) {
    if (this.limitations.isEmpty) {
      throw ArgumentError('Partial analysis requires a limitation');
    }
  }
  final T value;
  final List<String> limitations;
}

final class AnalysisUnavailable<T> extends AnalysisOutcome<T> {
  const AnalysisUnavailable(this.reason);
  final String reason;
}

final class AnalysisFailure<T> extends AnalysisOutcome<T> {
  const AnalysisFailure(this.reason);
  final String reason;
}

/// Immutable source and capability inventory; no analyzer-server or SDK objects.
/// Capabilities are explicitly reported by the context provider for this snapshot.
final class AnalysisSnapshot {
  AnalysisSnapshot({
    required this.id,
    required Map<String, String> sources,
    required Map<EvidenceCapability, AnalysisOutcome<void>> capabilities,
  }) : sources = Map.unmodifiable({
         for (final entry in sources.entries)
           _relativePath(entry.key): entry.value,
       }),
       capabilities = Map.unmodifiable(capabilities);

  final String id;
  final Map<String, String> sources;
  final Map<EvidenceCapability, AnalysisOutcome<void>> capabilities;

  AnalysisOutcome<void> availability(EvidenceCapability capability) =>
      capabilities[capability] ??
      const AnalysisUnavailable<void>('Capability was not supplied');
}

/// Immutable results retain partial findings without claiming a complete scan.
final class AnalysisResult {
  AnalysisResult({
    required this.snapshotId,
    required Iterable<Finding> findings,
    required Map<String, AnalysisOutcome<void>> ruleOutcomes,
  }) : findings = List.unmodifiable(findings),
       ruleOutcomes = Map.unmodifiable(ruleOutcomes);

  final String snapshotId;
  final List<Finding> findings;
  final Map<String, AnalysisOutcome<void>> ruleOutcomes;
}
