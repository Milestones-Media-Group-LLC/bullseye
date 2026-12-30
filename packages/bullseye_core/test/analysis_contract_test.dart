import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  RuleDefinition rule(EvidenceCapability capability) => RuleDefinition(
    id: 'state.flag_soup',
    category: 'state',
    classification: RuleClassification.probableAntiPattern,
    scope: RuleScope.file,
    defaultSeverity: Severity.warning,
    requiredCapability: capability,
    remediation: 'Use explicit state.',
  );

  test('dotted identity projects to existing native name', () {
    expect(rule(EvidenceCapability.pattern).diagnosticName, 'state_flag_soup');
  });

  test('UTF-16 offsets and one-based columns, including CRLF', () {
    final span = SourceSpan(path: 'lib/a.dart', offset: 5, length: 1);
    expect(span.locate('a\r\n😀b'), (line: 2, column: 3));
    expect(() => span.locate('a'), throwsRangeError);
    expect(
      () => SourceSpan(path: '../a.dart', offset: 0, length: 1),
      throwsArgumentError,
    );
    expect(
      () => SourceSpan(path: 'lib/a.dart', offset: -1, length: 1),
      throwsArgumentError,
    );
  });

  test('workspace evidence can omit a source span', () {
    final evidence = GraphEvidence('Dependency edge', nodeIds: ['a', 'b']);
    expect(evidence.span, isNull);
    expect(() => evidence.nodeIds.add('c'), throwsUnsupportedError);
  });

  test('pattern evidence cannot satisfy a semantic requirement', () {
    expect(
      () => Finding(
        id: 'one',
        rule: rule(EvidenceCapability.semantic),
        observation: 'A declaration',
        evidence: [const PatternEvidence('name match')],
      ),
      throwsArgumentError,
    );
  });

  test('finding and snapshot defensively copy input collections', () {
    final evidence = <Evidence>[const PatternEvidence('match')];
    final finding = Finding(
      id: 'one',
      rule: rule(EvidenceCapability.pattern),
      observation: 'Observed flag',
      evidence: evidence,
    );
    evidence.clear();
    expect(finding.evidence, hasLength(1));
    expect(() => finding.evidence.clear(), throwsUnsupportedError);
    final sources = {'lib/a.dart': 'class A {}'};
    final snapshot = AnalysisSnapshot(
      id: 's1',
      sources: sources,
      capabilities: {},
    );
    sources.clear();
    expect(snapshot.sources, hasLength(1));
    expect(
      snapshot.availability(EvidenceCapability.semantic),
      isA<AnalysisUnavailable<void>>(),
    );
  });

  test('partial outcome requires a limitation', () {
    expect(() => AnalysisPartial<int>(1, []), throwsArgumentError);
    expect(
      AnalysisPartial<int>(1, ['unresolved package']).limitations,
      hasLength(1),
    );
  });

  test('legacy Hit wire format remains unchanged', () {
    const hit = Hit(
      group: 'state',
      rule: 'state.flag_soup',
      file: 'a.dart',
      line: 2,
      fix: 'Use explicit state.',
    );
    expect(hit.toJson(), {
      'group': 'state',
      'rule': 'state.flag_soup',
      'file': 'a.dart',
      'line': 2,
      'fix': 'Use explicit state.',
      'severity': 'warning',
      'confidence': 'heuristic',
    });
  });
}
