import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'findings.dart';

/// Reports the same file-level misses as `bullseye map`, inside `dart analyze`.
class BullseyeRule extends MultiAnalysisRule {
  BullseyeRule()
      : super(
          name: 'bullseye',
          description: 'Screens that cannot represent an illegal state, and the template look around them.',
        );

  @override
  List<DiagnosticCode> get diagnosticCodes => bullseyeCodes;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final BullseyeRule rule;
  final RuleContext context;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final unit = context.currentUnit;
    if (unit == null) return;
    final path = unit.file.path;
    for (final finding in findingsFor(path, unit.content)) {
      rule.reportAtOffset(
        finding.offset,
        finding.length,
        diagnosticCode: codeFor(finding.rule),
        arguments: [finding.fix],
      );
    }
  }
}
