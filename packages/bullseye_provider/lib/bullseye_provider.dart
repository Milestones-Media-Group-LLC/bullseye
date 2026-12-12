// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = ProviderPlugin();

class ProviderPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_app_god,
    _state_provider_listen,
    _state_provider_mutate,
  ];

  const ProviderPlugin()
      : super(
          id: 'provider',
          advice: 'ChangeNotifier holding the sealed union, Consumer view',
        );

  @override
  String? stackOf(String pubspec) => RegExp(r'^\s+provider\s*:', multiLine: true).hasMatch(pubspec) ? id : null;

  @override
  String? ownerOf(TypeDecl type) => type.supertype == 'ChangeNotifier' ? id : null;

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'package:provider/')) owners.add('imports provider');
    if (file.code.contains('ChangeNotifierProvider') || file.code.contains('Consumer<')) owners.add('provider');
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hits = scanLines(file, [
      LineRule(
        group: _state_app_god.category,
        rule: _state_app_god.id,
        pattern: r'\bclass\s+(AppState|ApplicationState|MainState)\s+extends\s+ChangeNotifier\b',
        fix: _state_app_god.remediation,
      ),
      LineRule(
        group: _state_provider_listen.category,
        rule: _state_provider_listen.id,
        pattern: r'\bProvider\.of\s*<',
        fix: _state_provider_listen.remediation,
      ),
    ]);
    if (file.code.contains('notifyListeners(') && RegExp(r'\.(add|remove)\(').hasMatch(file.code)) {
      hits.add(Hit(
        group: _state_provider_mutate.category,
        rule: _state_provider_mutate.id,
        file: file.path,
        line: 1,
        fix: _state_provider_mutate.remediation,
      ));
    }
    return hits;
  }
}

final _state_app_god = RuleDefinition(
  id: 'state.app_god',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One ChangeNotifier per screen, holding that screen\'s union. Not one model for the app.',
);

final _state_provider_listen = RuleDefinition(
  id: 'state.provider.listen',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'context.watch or Consumer in build. context.read in a callback. Provider.of without listen: false throws from initState.',
);

final _state_provider_mutate = RuleDefinition(
  id: 'state.provider.mutate',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Assign a new subtype, then notifyListeners. Mutating a list in place hides illegal states.',
);
