// ignore_for_file: non_constant_identifier_names

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'analysis_contract.dart';
import 'model.dart';
import 'plugin.dart';
import 'rules.dart';
import 'syntax.dart';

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
    final hits = scanLines(file, [
      LineRule(
        group: _state_flag_soup.category,
        rule: _state_flag_soup.id,
        // Public or private, typed or inferred: `bool isLoading`, `var _isSaving = false`.
        pattern: r'\b(?:bool\s+_?(?:is|has)(?:Loading|Error|Busy|Saving|Submitting)\b|var\s+_?(?:is|has)(?:Loading|Error|Busy|Saving|Submitting)\s*=\s*(?:true|false)\b)',
        fix: _state_flag_soup.remediation,
      ),
      LineRule(
        group: _logic_print.category,
        rule: _logic_print.id,
        pattern: r'\b(print|debugPrint)\s*\(',
        fix: _logic_print.remediation,
      ),
    ]);
    if (!_isTestPath(file.path)) {
      final visitor = _CoreSyntax(file);
      file.unit.accept(visitor);
      hits.addAll(visitor.hits);
    }
    return hits;
  }
}

class _CoreSyntax extends RecursiveAstVisitor<void> {
  _CoreSyntax(this.file);

  final ParsedFile file;
  final hits = <Hit>[];

  @override
  void visitCatchClause(CatchClause node) {
    // A catch that rethrows, reports, or recovers has statements; only a
    // block with none hides the failure.
    if (node.body.statements.isEmpty) {
      hits.add(syntaxHit(file, node,
          group: _logic_empty_catch.category,
          rule: _logic_empty_catch.id,
          fix: _logic_empty_catch.remediation,
          evidence: 'catch block has no statements'));
    }
    super.visitCatchClause(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final constructor = node.constructorName;
    if (constructor.type.name.lexeme == 'Future' && constructor.name?.name == 'delayed') {
      _checkDelay(node, node.argumentList);
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    if (node.methodName.name == 'delayed' && target is SimpleIdentifier && target.name == 'Future') {
      _checkDelay(node, node.argumentList);
    }
    super.visitMethodInvocation(node);
  }

  /// A fake delay waits a hard-coded, nonzero time. Waiting a computed
  /// duration (a clock, a backoff) or zero (yielding a turn) is real work.
  void _checkDelay(AstNode call, ArgumentList arguments) {
    final positional = arguments.arguments.whereType<Expression>();
    if (positional.isEmpty) return;
    final duration = positional.first;
    if (invokedTypeName(duration) != 'Duration') return;
    final values = [
      for (final argument in (switch (duration) {
        InstanceCreationExpression(:final argumentList) => argumentList,
        MethodInvocation(:final argumentList) => argumentList,
        _ => null,
      })?.arguments ?? const <Argument>[])
        argument.argumentExpression,
    ];
    if (values.isEmpty || values.any((v) => v is! IntegerLiteral && v is! DoubleLiteral)) return;
    if (values.every((v) => v.toSource() == '0' || v.toSource() == '0.0')) return;
    hits.add(syntaxHit(file, call,
        group: _logic_fake_delay.category,
        rule: _logic_fake_delay.id,
        fix: _logic_fake_delay.remediation,
        evidence: 'Future.delayed with literal ${duration.toSource()}'));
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
  requiredCapability: EvidenceCapability.syntax,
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
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'Wait on the real load. A delay exists so a spinner can be seen.',
);
