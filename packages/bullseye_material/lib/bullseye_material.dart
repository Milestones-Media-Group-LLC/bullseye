// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = MaterialPlugin();

class MaterialPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _ux_purple_seed,
    _ux_fullscreen_spinner,
    _ux_heavy_type,
    _ux_template_font,
    _ux_glass,
    _ux_material_card_elevation,
  ];

  const MaterialPlugin() : super(id: 'material', advice: '');

  @override
  List<Hit> scan(ParsedFile file) {
    if (!importsMaterial(file)) return const [];
    final hits = scanLines(file, [
      LineRule(
        group: _ux_purple_seed.category,
        rule: _ux_purple_seed.id,
        pattern: r'\bColors\.deepPurple\b|\bColors\.purpleAccent\b|\bprimarySwatch\s*:\s*Colors\.purple\b',
        fix: _ux_purple_seed.remediation,
      ),
      LineRule(
        group: _ux_fullscreen_spinner.category,
        rule: _ux_fullscreen_spinner.id,
        pattern: r'\bCircularProgressIndicator\s*\(',
        fix: _ux_fullscreen_spinner.remediation,
      ),
      LineRule(
        group: _ux_heavy_type.category,
        rule: _ux_heavy_type.id,
        pattern: r'\bFontWeight\.(bold|w8\d\d|w9\d\d)\b',
        fix: _ux_heavy_type.remediation,
      ),
      LineRule(
        group: _ux_template_font.category,
        rule: _ux_template_font.id,
        pattern: r'\bGoogleFonts\.(poppins|montserrat|plusJakartaSans)\b',
        fix: _ux_template_font.remediation,
      ),
      LineRule(
        group: _ux_glass.category,
        rule: _ux_glass.id,
        pattern: r'\bBackdropFilter\s*\(',
        fix: _ux_glass.remediation,
      ),
      LineRule(
        group: _ux_material_card_elevation.category,
        rule: _ux_material_card_elevation.id,
        pattern: r'\belevation\s*:\s*(?:[4-9]|\d{2,})\b',
        fix: _ux_material_card_elevation.remediation,
      ),
    ]);
    // A spinner replaces the page when it is centered in a region of a screen
    // that has no app bar. One in a button, or under a kept bar, does not.
    final keepsBar = file.code.contains('appBar:');
    final lines = file.code.split('\n');
    hits.removeWhere(
      (hit) =>
          hit.rule == _ux_fullscreen_spinner.id &&
          (keepsBar ||
              !lines
                  .sublist(hit.line < 2 ? 0 : hit.line - 2, hit.line)
                  .any((line) => line.contains('Center('))),
    );
    return hits;
  }
}

final _ux_purple_seed = RuleDefinition(
  id: 'ux.purple_seed',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One accent from the product. Purple is the Material template, not a brand.',
);

final _ux_fullscreen_spinner = RuleDefinition(
  id: 'ux.fullscreen_spinner',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'If this replaces the scaffold, keep the bar and mark the region. A refresh must not clear the page.',
);

final _ux_heavy_type = RuleDefinition(
  id: 'ux.heavy_type',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Weight 400 or 500. Hierarchy comes from size and color.',
);

final _ux_template_font = RuleDefinition(
  id: 'ux.template_font',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Use the family the direction names, usually the theme.',
);

final _ux_glass = RuleDefinition(
  id: 'ux.glass',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation:
      'A raised surface and a hairline. Blur is the Material template.',
);

final _ux_material_card_elevation = RuleDefinition(
  id: 'ux.material.card_elevation',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'A hairline, or no shadow. Elevation is not hierarchy.',
);
