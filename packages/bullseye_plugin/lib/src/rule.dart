import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart' show DiagnosticCode, LintCode;

import 'findings.dart';

/// One warning rule per diagnostic code.
///
/// analysis_server_plugin 0.3.26 disables a warning rule by rule name.
/// A single rule named `bullseye` cannot see `state_flag_soup: false`, and the
/// server then reports that disabled code as INFO.
class BullseyeRule extends MultiAnalysisRule {
  BullseyeRule(this.code)
    : super(
        name: code.lowerCaseName,
        description: 'Bullseye ${code.lowerCaseName}',
      );

  final LintCode code;

  @override
  List<DiagnosticCode> get diagnosticCodes => [code];

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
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
      if (codeFor(finding.rule) != rule.code) continue;
      rule.reportAtOffset(
        finding.offset,
        finding.length,
        diagnosticCode: codeFor(finding.rule),
        arguments: [finding.fix],
      );
    }
  }
}
