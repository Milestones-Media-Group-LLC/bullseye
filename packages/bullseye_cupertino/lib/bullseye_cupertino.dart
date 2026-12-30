// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = CupertinoPlugin();

class CupertinoPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _ux_cupertino_spinner,
    _ux_cupertino_system_color,
    _ux_cupertino_mixed_buttons,
  ];

  const CupertinoPlugin() : super(id: 'cupertino', advice: '');

  @override
  List<Hit> scan(ParsedFile file) {
    if (!importsCupertino(file)) return const [];
    final hits = scanLines(file, [
      LineRule(
        group: _ux_cupertino_spinner.category,
        rule: _ux_cupertino_spinner.id,
        pattern: r'\bCupertinoActivityIndicator\s*\(',
        fix: _ux_cupertino_spinner.remediation,
      ),
      LineRule(
        group: _ux_cupertino_system_color.category,
        rule: _ux_cupertino_system_color.id,
        pattern: r'\bCupertinoColors\.system',
        fix: _ux_cupertino_system_color.remediation,
      ),
    ]);
    final mixesButtons =
        file.code.contains('CupertinoButton') &&
        (file.code.contains('ElevatedButton') ||
            file.code.contains('FilledButton') ||
            file.code.contains('TextButton'));
    if (mixesButtons) {
      hits.add(
        Hit(
          group: _ux_cupertino_mixed_buttons.category,
          rule: _ux_cupertino_mixed_buttons.id,
          file: file.path,
          line: 1,
          fix: _ux_cupertino_mixed_buttons.remediation,
        ),
      );
    }
    return hits;
  }
}

final _ux_cupertino_spinner = RuleDefinition(
  id: 'ux.cupertino.spinner',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'If this replaces the scaffold, keep the bar and mark the region. A refresh must not clear the page.',
);

final _ux_cupertino_system_color = RuleDefinition(
  id: 'ux.cupertino.system_color',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'A system color is not the product accent. Take the accent from the direction.',
);

final _ux_cupertino_mixed_buttons = RuleDefinition(
  id: 'ux.cupertino.mixed_buttons',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One button family on a screen. Cupertino and Material buttons together means the kit was not chosen.',
);
