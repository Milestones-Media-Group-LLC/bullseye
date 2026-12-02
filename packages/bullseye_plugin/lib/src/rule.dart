import 'dart:io';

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
    final report = _reportFor(context);
    if (report == null) return;
    for (final finding in report.findings) {
      final code = codeFor(finding.rule);
      if (code == null || code != rule.code) continue;
      rule.reportAtOffset(
        finding.offset,
        finding.length,
        diagnosticCode: code,
        arguments: [finding.fix],
      );
    }
  }
}

/// Reports a broken `bullseye.json` once. Domain rules still report their
/// own findings so one bad policy file does not blank the file.
class BullseyePolicyRule extends MultiAnalysisRule {
  BullseyePolicyRule()
    : super(
        name: policyFailureCode.lowerCaseName,
        description: 'Bullseye policy could not be applied',
      );

  @override
  List<DiagnosticCode> get diagnosticCodes => const [policyFailureCode];

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCompilationUnit(this, _PolicyVisitor(this, context));
  }
}

class _PolicyVisitor extends SimpleAstVisitor<void> {
  _PolicyVisitor(this.rule, this.context);

  final BullseyePolicyRule rule;
  final RuleContext context;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final error = _reportFor(context)?.policyError;
    if (error == null) return;
    rule.reportAtOffset(
      0,
      1,
      diagnosticCode: policyFailureCode,
      arguments: [error],
    );
  }
}

NativeFileReport? _reportFor(RuleContext context) {
  final unit = context.currentUnit;
  if (unit == null) return null;
  final filePath = unit.file.path;
  final root = context.package?.root.path;
  return nativeReport(
    filePath,
    unit.content,
    root: root == null ? null : Directory(root),
    relativePath: root == null ? null : relativeToRoot(root, filePath),
  );
}

/// Root-relative path using `/`, or null when [filePath] is outside [rootPath].
String? relativeToRoot(String rootPath, String filePath) {
  final root = Directory(rootPath).absolute.path;
  final file = File(filePath).absolute.path;
  final separator = Platform.pathSeparator;
  final prefix = root.endsWith(separator) ? root : '$root$separator';
  if (!file.startsWith(prefix)) return null;
  final relative = file.substring(prefix.length).replaceAll(separator, '/');
  if (relative.isEmpty || relative.startsWith('/')) return null;
  return relative;
}
