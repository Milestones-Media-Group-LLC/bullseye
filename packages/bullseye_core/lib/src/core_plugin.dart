// ignore_for_file: non_constant_identifier_names

import 'analysis_contract.dart';
import 'model.dart';
import 'plugin.dart';
import 'rules.dart';

/// Language rules. They apply to every Dart file, Flutter or not.
class CorePlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_flag_soup,
    _logic_empty_catch,
    _logic_print,
    _logic_fake_delay,
  ];

  const CorePlugin() : super(id: 'core', advice: '');

  @override
  String? ownerOf(TypeDecl type) => type.isSealed ? 'sealed-state' : null;

  @override
  List<Hit> scan(ParsedFile file) {
    final isTest = _isTestPath(file.path);
    return scanLines(file, [
      LineRule(
        group: _state_flag_soup.category,
        rule: _state_flag_soup.id,
        // Public or private, typed or inferred: `bool isLoading`, `var _isSaving = false`.
        pattern: r'\b(?:bool\s+_?(?:is|has)(?:Loading|Error|Busy|Saving|Submitting)\b|var\s+_?(?:is|has)(?:Loading|Error|Busy|Saving|Submitting)\s*=\s*(?:true|false)\b)',
        fix: _state_flag_soup.remediation,
      ),
      if (!isTest)
        LineRule(
          group: _logic_empty_catch.category,
          rule: _logic_empty_catch.id,
          pattern: r'\bcatch\s*\(\s*_',
          fix: _logic_empty_catch.remediation,
        ),
      LineRule(
        group: _logic_print.category,
        rule: _logic_print.id,
        pattern: r'\b(print|debugPrint)\s*\(',
        fix: _logic_print.remediation,
      ),
      if (!isTest)
        LineRule(
          group: _logic_fake_delay.category,
          rule: _logic_fake_delay.id,
          pattern: r'\bFuture\s*(?:<[^()]*?>)?\s*\.delayed\s*\(',
          fix: _logic_fake_delay.remediation,
        ),
    ]);
  }
}

bool _isTestPath(String path) {
  final normalized = path.replaceAll('\\', '/');
  return normalized.startsWith('test/') ||
      normalized.startsWith('integration_test/') ||
      normalized.contains('/test/') ||
      normalized.contains('/integration_test/');
}

const BullseyePlugin languagePlugin = CorePlugin();

final _state_flag_soup = RuleDefinition(
  id: 'state.flag_soup',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Replace the flag with a sealed subtype. Loading and failure carry only their own data.',
);

final _logic_empty_catch = RuleDefinition(
  id: 'logic.empty_catch',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'The failed arm of the union, or rethrow. An empty catch hides the failure.',
);

final _logic_print = RuleDefinition(
  id: 'logic.print',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Remove it. Logs are not a UI.',
);

final _logic_fake_delay = RuleDefinition(
  id: 'logic.fake_delay',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Wait on the real load. A delay exists so a spinner can be seen.',
);
