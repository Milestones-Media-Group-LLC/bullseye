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
  _CoreSyntax(this.file)
    : sealedNames = {...sealedTypeNames(file.unit), ...?file.knownSealedTypes};

  final ParsedFile file;
  final Set<String> sealedNames;
  final hits = <Hit>[];

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    _checkFlagSoup(node);
    super.visitClassDeclaration(node);
  }

  void _checkFlagSoup(ClassDeclaration node) {
    if (isSealedClass(node) || isSealedSubtype(node, sealedNames)) return;
    final superclass = superclassName(node);
    final isWidgetConfig =
        superclass != null && _widgetConfigSuperclasses.contains(superclass);

    final fields = [
      for (final field in classFields(node))
        if (!isWidgetConfig || !field.isFinal) field,
    ];
    if (fields.isEmpty) return;

    final className = node.namePart.typeName.lexeme;
    var emittedPhaseFlag = false;

    for (final field in fields) {
      if (!field.isBoolean) continue;
      if (_isBooleanPhaseFlag(field.name)) {
        emittedPhaseFlag = true;
        hits.add(
          syntaxHit(
            file,
            field.variable,
            group: _state_flag_soup.category,
            rule: _state_flag_soup.id,
            fix: _state_flag_soup.remediation,
            evidence: 'boolean phase flag ${field.name} on $className',
          ),
        );
      }
    }

    if (emittedPhaseFlag) return;

    final statusOrModeFields = <ClassField>[
      for (final field in fields)
        if (_isStatusFlagOrModeField(field, sealedNames)) field,
    ];
    if (statusOrModeFields.isEmpty) return;

    final nullablePayloadFields = <ClassField>[
      for (final field in fields)
        if (_isNullableErrorOrPayloadField(field)) field,
    ];
    if (nullablePayloadFields.isEmpty) return;

    final primary = statusOrModeFields.first;
    final pairedNames = _formatFieldList(nullablePayloadFields);
    hits.add(
      syntaxHit(
        file,
        primary.variable,
        group: _state_flag_soup.category,
        rule: _state_flag_soup.id,
        fix: _state_flag_soup.remediation,
        evidence:
            'state bag on $className pairs ${primary.name} with nullable $pairedNames',
      ),
    );
  }

  @override
  void visitCatchClause(CatchClause node) {
    // A catch that rethrows, reports, or recovers has statements; only a
    // block with none hides the failure.
    if (node.body.statements.isEmpty) {
      hits.add(
        syntaxHit(
          file,
          node,
          group: _logic_empty_catch.category,
          rule: _logic_empty_catch.id,
          fix: _logic_empty_catch.remediation,
          evidence: 'catch block has no statements',
        ),
      );
    }
    super.visitCatchClause(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final constructor = node.constructorName;
    if (constructor.type.name.lexeme == 'Future' &&
        constructor.name?.name == 'delayed') {
      _checkDelay(node, node.argumentList);
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    if (node.methodName.name == 'delayed' &&
        target is SimpleIdentifier &&
        target.name == 'Future') {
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
      for (final argument
          in (switch (duration) {
                InstanceCreationExpression(:final argumentList) => argumentList,
                MethodInvocation(:final argumentList) => argumentList,
                _ => null,
              })?.arguments ??
              const <Argument>[])
        argument.argumentExpression,
    ];
    if (values.isEmpty ||
        values.any((v) => v is! IntegerLiteral && v is! DoubleLiteral)) {
      return;
    }
    if (values.every((v) => v.toSource() == '0' || v.toSource() == '0.0')) {
      return;
    }
    hits.add(
      syntaxHit(
        file,
        call,
        group: _logic_fake_delay.category,
        rule: _logic_fake_delay.id,
        fix: _logic_fake_delay.remediation,
        evidence: 'Future.delayed with literal ${duration.toSource()}',
      ),
    );
  }
}

const _widgetConfigSuperclasses = {
  'StatelessWidget',
  'StatefulWidget',
  'ConsumerWidget',
  'ConsumerStatefulWidget',
  'HookWidget',
  'HookConsumerWidget',
  'StatefulHookWidget',
  'StatefulHookConsumerWidget',
};

final _leadingUnderscores = RegExp(r'^_+');

final _booleanPhaseFlagPattern = RegExp(
  r'^(?:'
  r'(?:is|has)(?:[A-Z][a-z0-9]*)?(?:Loading|Error|Busy|Saving|Submitting|Fetching|Syncing|Uploading|Deleting)'
  r'|[a-z][a-zA-Z0-9]*Is(?:Loading|Error|Busy|Saving|Submitting|Fetching|Syncing|Uploading|Deleting)'
  r'|(?:loading|busy|saving|submitting|fetching|syncing|uploading|deleting)'
  r')(?:[A-Z0-9].*)?$',
);

final _booleanStatusFlagPattern = RegExp(
  r'^(?:'
  r'(?:cleared|ready|loaded|done|failed|empty|resolved|connected|disconnected|idle|pending|initialized|authenticated|dirty|error|succeeded|completed|cancelled|canceled|offline|online|live|refreshing)'
  r'|(?:is|has|was)(?:Cleared|Ready|Loaded|Done|Failed|Empty|Resolved|Connected|Disconnected|Idle|Pending|Initialized|Authenticated|Dirty|Error|Succeeded|Completed|Cancelled|Canceled|Offline|Online|Live|Refreshing|Data|Result|Value|Content|Passage)'
  r'|[a-z][a-zA-Z0-9]*Is(?:Cleared|Ready|Loaded|Done|Failed|Empty|Resolved|Connected|Disconnected|Idle|Pending|Initialized|Authenticated|Dirty|Succeeded|Completed|Cancelled|Canceled|Offline|Online|Live|Refreshing)'
  r')(?:[A-Z0-9].*)?$',
);

final _modeFieldPattern = RegExp(
  r'^(?:[a-z][a-zA-Z0-9]*)?(?:Mode|Status|Phase|Step|Stage|mode|status|phase|step|stage)$',
);

const _nonPayloadNullableTypes = {
  'Timer',
  'Ticker',
  'StreamSubscription',
  'Future',
  'FocusNode',
  'OverlayEntry',
  'Key',
  'GlobalKey',
  'VoidCallback',
  'Function',
  'WebSocket',
};

const _nonFlagModeTypes = {
  'double',
  'int',
  'num',
  'String',
  'Duration',
  'ThemeMode',
  'ValueNotifier',
};

bool _isBooleanPhaseFlag(String name) {
  final clean = name.replaceFirst(_leadingUnderscores, '');
  return clean.isNotEmpty && _booleanPhaseFlagPattern.hasMatch(clean);
}

bool _isStatusFlagOrModeField(ClassField field, Set<String> sealedNames) {
  final clean = field.name.replaceFirst(_leadingUnderscores, '');
  if (clean.isEmpty) return false;
  if (field.isBoolean) return _booleanStatusFlagPattern.hasMatch(clean);
  if (field.isNullable) return false;
  final typeName = field.typeName;
  if (typeName != null &&
      (_nonFlagModeTypes.contains(typeName) ||
          sealedNames.contains(typeName))) {
    return false;
  }
  return _modeFieldPattern.hasMatch(clean);
}

bool _isNullableErrorOrPayloadField(ClassField field) {
  if (!field.isNullable) return false;
  final type = field.type;
  if (type is GenericFunctionType) return false;
  final typeName = field.typeName;
  if (typeName == null) return true;
  if (_nonPayloadNullableTypes.contains(typeName)) return false;
  if (typeName.endsWith('Controller') ||
      typeName.endsWith('Callback') ||
      typeName.endsWith('Key')) {
    return false;
  }
  return true;
}

String _formatFieldList(List<ClassField> fields) {
  const maxListed = 3;
  final names = fields.take(maxListed).map((field) => field.name).join(', ');
  final remaining = fields.length - maxListed;
  return remaining > 0 ? '$names (+$remaining more)' : names;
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
  requiredCapability: EvidenceCapability.syntax,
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
  remediation:
      'Wait on the real load. A delay exists so a spinner can be seen.',
);
