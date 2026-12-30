// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = GetxPlugin();

class GetxPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_obs_field,
    _state_get_put_in_build,
    _state_getx_snackbar,
    _state_getx_context,
    _state_getx_permanent,
    _state_getx_obx_wide,
  ];

  const GetxPlugin()
    : super(
        id: 'getx',
        advice: 'GetxController field plus update(), GetBuilder view',
      );

  @override
  Set<String> get packages => const {'get'};

  @override
  String? stackOf(String pubspec) =>
      RegExp(r'^\s+get\s*:', multiLine: true).hasMatch(pubspec) ? id : null;

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name.contains('Getx') || name == 'GetView' || name == 'GetWidget') {
      return id;
    }
    return null;
  }

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'package:get/')) owners.add('imports getx');
  }

  @override
  List<Hit> scan(ParsedFile file) {
    return scanLines(file, [
      LineRule(
        group: _state_obs_field.category,
        rule: _state_obs_field.id,
        pattern: r'\.obs\b',
        fix: _state_obs_field.remediation,
      ),
      LineRule(
        group: _state_get_put_in_build.category,
        rule: _state_get_put_in_build.id,
        pattern: r'\bGet\.put\s*\(',
        fix: _state_get_put_in_build.remediation,
        inBuild: true,
      ),
      LineRule(
        group: _state_getx_snackbar.category,
        rule: _state_getx_snackbar.id,
        pattern: r'\bGet\.(snackbar|dialog|bottomSheet)\s*\(',
        fix: _state_getx_snackbar.remediation,
      ),
      LineRule(
        group: _state_getx_context.category,
        rule: _state_getx_context.id,
        pattern: r'\bGet\.context\s*!',
        fix: _state_getx_context.remediation,
      ),
      LineRule(
        group: _state_getx_permanent.category,
        rule: _state_getx_permanent.id,
        pattern: r'\bpermanent\s*:\s*true\b',
        fix: _state_getx_permanent.remediation,
      ),
      LineRule(
        group: _state_getx_obx_wide.category,
        rule: _state_getx_obx_wide.id,
        pattern: r'\bObx\s*\(',
        fix: _state_getx_obx_wide.remediation,
      ),
    ]);
  }
}

final _state_obs_field = RuleDefinition(
  id: 'state.obs_field',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One sealed value, then update(). Do not observe each flag.',
);

final _state_get_put_in_build = RuleDefinition(
  id: 'state.get_put_in_build',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Register the controller once, in the binding or GetBuilder.init, not in build.',
);

final _state_getx_snackbar = RuleDefinition(
  id: 'state.getx.snackbar',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'A mode the person must see is an arm of the union. Get.snackbar is not the design system.',
);

final _state_getx_context = RuleDefinition(
  id: 'state.getx.context',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Pass the context from the widget. Get.context is null often enough to crash.',
);

final _state_getx_permanent = RuleDefinition(
  id: 'state.getx.permanent',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Do not keep the controller permanent across logout or an account switch.',
);

final _state_getx_obx_wide = RuleDefinition(
  id: 'state.getx.obx_wide',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Prefer GetBuilder on the union. If you use Obx, the reactive value is the whole union, around the smallest widget.',
);
