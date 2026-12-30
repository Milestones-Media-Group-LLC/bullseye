import 'analysis_contract.dart';
import 'plugin.dart';

/// Deterministic immutable catalog. No analyzer or transport dependency.
final class RuleRegistry {
  RuleRegistry(Iterable<RuleDefinition> definitions)
    : this._(
        List<RuleDefinition>.of(definitions)
          ..sort((a, b) => a.id.compareTo(b.id)),
      );

  RuleRegistry._(List<RuleDefinition> definitions)
    : definitions = List.unmodifiable(definitions),
      _byId = _index(definitions, (rule) => rule.id, 'rule ID'),
      _byDiagnostic = _index(
        definitions,
        (rule) => rule.diagnosticName,
        'diagnostic name',
      ) {
    if (_byDiagnostic.containsKey('bullseye')) {
      throw ArgumentError('The bullseye diagnostic name is reserved');
    }
  }

  factory RuleRegistry.fromPlugins(Iterable<BullseyePlugin> plugins) {
    final domains = <String>{};
    final definitions = <RuleDefinition>[];
    for (final plugin in plugins) {
      if (!domains.add(plugin.id)) {
        throw ArgumentError('Duplicate domain: ${plugin.id}');
      }
      definitions.addAll(plugin.ruleDefinitions);
    }
    return RuleRegistry(definitions);
  }

  final List<RuleDefinition> definitions;
  final Map<String, RuleDefinition> _byId;
  final Map<String, RuleDefinition> _byDiagnostic;

  RuleDefinition? find(String id) => _byId[id];

  RuleDefinition require(String id) =>
      find(id) ?? (throw StateError('Unknown rule ID: $id'));

  RuleDefinition? findDiagnostic(String name) => _byDiagnostic[name];

  Iterable<RuleDefinition> forScope(RuleScope scope) =>
      definitions.where((rule) => rule.scope == scope);

  static Map<String, RuleDefinition> _index(
    Iterable<RuleDefinition> definitions,
    String Function(RuleDefinition) keyOf,
    String kind,
  ) {
    final result = <String, RuleDefinition>{};
    for (final rule in definitions) {
      final key = keyOf(rule);
      if (result.containsKey(key)) {
        throw ArgumentError('Duplicate $kind: $key');
      }
      result[key] = rule;
    }
    return Map.unmodifiable(result);
  }
}
