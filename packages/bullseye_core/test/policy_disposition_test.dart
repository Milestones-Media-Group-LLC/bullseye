import 'dart:convert';
import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

const hit = Hit(
  group: 'logic',
  rule: 'logic.print',
  file: 'lib/a.dart',
  line: 1,
  fix: 'Remove print',
  evidence: 'print(',
);

void main() {
  late Directory sandbox;
  late Directory root;
  late RuleRegistry registry;

  setUp(() {
    sandbox = Directory.systemTemp.createTempSync('bullseye-policy-');
    root = Directory('${sandbox.path}/workspace')..createSync();
    registry = RuleRegistry.fromPlugins([languagePlugin]);
    Directory('${root.path}/lib/nested').createSync(recursive: true);
  });
  tearDown(() => sandbox.deleteSync(recursive: true));

  void writePolicy(Directory dir, Map<String, Object?> json) =>
      File('${dir.path}/bullseye.json').writeAsStringSync(jsonEncode(json));

  test('raw findings and legacy hits survive effective suppression', () {
    final definition = registry.require('logic.print');
    final raw = Finding(
      id: '1',
      rule: definition,
      observation: 'print',
      evidence: [const PatternEvidence('print(')],
    );
    const policy = RulePolicy(
      disabled: {'logic.print'},
      severity: {'logic.print': Severity.error},
    );
    final decision = policy.evaluateFinding(raw, contextScope: RuleScope.file);
    expect(decision.raw, same(raw));
    expect(decision.disposition, isA<ReportSuppressed>());
    final legacy = policy.evaluateHit(
      hit,
      registry: registry,
      contextScope: RuleScope.file,
    );
    expect(legacy.raw, same(hit));
    expect(projectHits([legacy]), isEmpty);
    expect(raw.rule.defaultSeverity, Severity.warning);
    expect(hit.severity, Severity.warning);
    const eligible = RulePolicy(severity: {'logic.print': Severity.error});
    expect(eligible.apply([hit]).single.toJson(), {
      ...hit.toJson(),
      'severity': 'error',
    });
  });

  test('file context cannot report workspace-only or unknown rules', () {
    final workspaceRule = RuleDefinition(
      id: 'test.workspace',
      category: 'logic',
      classification: RuleClassification.probableAntiPattern,
      scope: RuleScope.workspace,
      defaultSeverity: Severity.warning,
      requiredCapability: EvidenceCapability.pattern,
      remediation: 'Review',
    );
    final raw = Finding(
      id: '2',
      rule: workspaceRule,
      observation: 'workspace',
      evidence: [const PatternEvidence('manifest')],
    );
    const policy = RulePolicy(disabled: {'test.workspace'});
    expect(
      policy.evaluateFinding(raw, contextScope: RuleScope.file).disposition,
      isA<ReportUnavailable>(),
    );
    expect(
      policy
          .evaluateFinding(raw, contextScope: RuleScope.workspace)
          .disposition,
      isA<ReportSuppressed>(),
    );
    expect(
      policy
          .evaluateHit(
            hit,
            registry: RuleRegistry([]),
            contextScope: RuleScope.file,
          )
          .disposition,
      isA<ReportUnavailable>(),
    );
    expect(const RulePolicy().apply([hit]).single.toJson(), hit.toJson());
  });

  test('nested overrides inherit suppressions and remain request-local', () {
    writePolicy(sandbox, {
      'disabledRules': ['logic.print'],
    });
    writePolicy(root, {
      'disabledRules': ['logic.empty_catch', 'future.rule'],
      'severity': {'logic.print': 'error'},
    });
    final nested = Directory('${root.path}/lib/nested');
    writePolicy(nested, {
      'severity': {'logic.print': 'info'},
    });
    final snapshot = PolicySnapshot.read(
      root,
      paths: ['lib/nested/a.dart', 'lib/a.dart', 'lib/nested/'],
    );
    expect(
      snapshot.forPath('lib/a.dart').severity['logic.print'],
      Severity.error,
    );
    expect(
      snapshot.forPath('lib/nested/a.dart').severity['logic.print'],
      Severity.info,
    );
    expect(
      snapshot.forPath('lib/nested/').disabled,
      contains('logic.empty_catch'),
    );
    expect(snapshot.rootPolicy.disabled, isNot(contains('logic.print')));
    expect(snapshot.unknownRuleIds(registry), ['future.rule']);
    expect(() => snapshot.rootPolicy.disabled.clear(), throwsUnsupportedError);
    expect(() => snapshot.forPath('other.dart'), throwsArgumentError);
    writePolicy(nested, {
      'disabledRules': ['logic.print'],
    });
    expect(
      snapshot.forPath('lib/nested/a.dart').disabled,
      isNot(contains('logic.print')),
    );
    final refreshed = PolicySnapshot.read(root, paths: ['lib/nested/a.dart']);
    expect(
      refreshed.forPath('lib/nested/a.dart').disabled,
      contains('logic.print'),
    );
  });

  test('invalid config and escaping paths fail explicitly', () {
    for (final path in [
      '../outside.dart',
      '/outside.dart',
      'lib/../x.dart',
      r'C:\outside.dart',
      'lib//x.dart',
      'lib/./x.dart',
    ]) {
      expect(
        () => PolicySnapshot.read(root, paths: [path]),
        throwsArgumentError,
      );
    }
    final child = Directory('${root.path}/lib/nested');
    for (final invalid in [
      {'extra': true},
      {
        'severity': {'logic.print': 'fatal'},
      },
      {
        'disabledRules': [1],
      },
    ]) {
      writePolicy(child, invalid);
      expect(
        () => PolicySnapshot.read(root, paths: ['lib/nested/a.dart']),
        throwsFormatException,
      );
    }
  });

  test('does not follow linked policy files or descendant directories', () {
    final outside = Directory('${sandbox.path}/outside')..createSync();
    writePolicy(outside, {
      'disabledRules': ['logic.print'],
    });
    Link('${root.path}/lib/alias').createSync(outside.path);
    expect(
      () => PolicySnapshot.read(root, paths: ['lib/alias/a.dart']),
      throwsA(isA<FileSystemException>()),
    );
    Link('${root.path}/bullseye.json')
        .createSync('${outside.path}/bullseye.json');
    expect(
      () => PolicySnapshot.read(root, paths: ['lib/a.dart']),
      throwsFormatException,
    );
  }, skip: Platform.isWindows ? 'Symlink privileges vary on Windows' : false);

  test(
    'map projects only eligible hits, retaining raw decisions and graph schema',
    () {
      File('${root.path}/lib/a.dart')
          .writeAsStringSync("void f() { print('a'); }");
      File('${root.path}/lib/nested/b.dart')
          .writeAsStringSync("void g() { print('b'); }");
      writePolicy(root, {
        'severity': {'logic.print': 'error'},
      });
      writePolicy(Directory('${root.path}/lib/nested'), {
        'disabledRules': ['logic.print'],
      });
      final map = mapDirectory(root);
      final decisions = map.policyDecisions.where(
        (d) => d.raw.rule == 'logic.print',
      );
      expect(decisions, hasLength(2));
      expect(
        decisions.where((d) => d.disposition is ReportSuppressed),
        hasLength(1),
      );
      final reported = map.graph.hits
          .where((h) => h.rule == 'logic.print')
          .single;
      expect(reported.file, 'lib/a.dart');
      expect(reported.severity, Severity.error);
      final json = map.graph.toJson();
      expect(json['schemaVersion'], 2);
      expect(Graph.fromJson(json).toJson(), json);
      expect(mapDirectory(root).graph.toJson(), json);
      final old = {
        ...json,
        'schemaVersion': 1,
        'hits': [
          {
            'group': 'logic',
            'rule': 'logic.print',
            'file': 'lib/a.dart',
            'line': 1,
            'fix': 'Remove print',
          },
        ],
      };
      final decoded = Graph.fromJson(old);
      expect(decoded.hits.single.severity, Severity.warning);
      expect(decoded.hits.single.confidence, Confidence.heuristic);
      expect(Graph.fromJson(decoded.toJson()).toJson(), decoded.toJson());
    },
  );
}
