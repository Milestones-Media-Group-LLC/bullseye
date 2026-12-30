// ignore_for_file: non_constant_identifier_names

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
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
  Set<String> get packages => const {'provider'};

  @override
  String? stackOf(String pubspec) =>
      RegExp(r'^\s+provider\s*:', multiLine: true).hasMatch(pubspec)
      ? id
      : null;

  @override
  String? ownerOf(TypeDecl type) =>
      type.supertype == 'ChangeNotifier' ? id : null;

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'package:provider/')) owners.add('imports provider');
    if (file.code.contains('ChangeNotifierProvider') ||
        file.code.contains('Consumer<')) {
      owners.add('provider');
    }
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
    for (final notifier
        in file.unit.declarations.whereType<ClassDeclaration>()) {
      if (notifier.extendsClause?.superclass.name.lexeme != 'ChangeNotifier') {
        continue;
      }
      hits.addAll(_inPlaceMutations(file, notifier));
    }
    return hits;
  }
}

/// Collection methods that change a list, set, or map in place.
const _mutators = {
  'add',
  'addAll',
  'insert',
  'insertAll',
  'remove',
  'removeAt',
  'removeLast',
  'removeWhere',
  'retainWhere',
  'clear',
  'sort',
  'putIfAbsent',
  'update',
};

/// In a ChangeNotifier method that calls notifyListeners, a field mutated
/// in place instead of replaced.
List<Hit> _inPlaceMutations(ParsedFile file, ClassDeclaration notifier) {
  final fields = {
    for (final member in notifier.body.members.whereType<FieldDeclaration>())
      for (final variable in member.fields.variables) variable.name.lexeme,
  };
  final hits = <Hit>[];
  for (final method in notifier.body.members.whereType<MethodDeclaration>()) {
    final calls = <MethodInvocation>[];
    method.body.accept(_Invocations(calls));
    if (!calls.any((c) => c.methodName.name == 'notifyListeners')) continue;
    for (final call in calls) {
      final target = switch (call.target) {
        SimpleIdentifier(:final name) => name,
        PropertyAccess(target: ThisExpression(), :final propertyName) =>
          propertyName.name,
        _ => null,
      };
      if (target != null &&
          fields.contains(target) &&
          _mutators.contains(call.methodName.name)) {
        hits.add(
          syntaxHit(
            file,
            call,
            group: _state_provider_mutate.category,
            rule: _state_provider_mutate.id,
            fix: _state_provider_mutate.remediation,
            evidence: 'field $target mutated in place before notifyListeners',
          ),
        );
      }
    }
  }
  return hits;
}

class _Invocations extends RecursiveAstVisitor<void> {
  _Invocations(this.calls);

  final List<MethodInvocation> calls;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    calls.add(node);
    super.visitMethodInvocation(node);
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
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'Assign a new subtype, then notifyListeners. Mutating a list in place hides illegal states.',
);
