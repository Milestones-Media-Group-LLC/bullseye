// ignore_for_file: non_constant_identifier_names

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = FlutterPlugin();

class FlutterPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_future_builder,
    _state_controller_in_build,
    _ux_screenutil,
    _ux_shrink_wrap,
    _ux_greeting,
    _ux_exception_string,
    _ux_media_query_size,
    _ux_emoji_icon,
    _logic_await_setstate_without_mounted,
    _logic_shell_modal_above_navigator,
    _state_double_owner,
  ];

  const FlutterPlugin()
    : super(
        id: 'flutter',
        advice:
            'StatefulWidget owns the union, StatelessWidget draws the switch',
      );

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name == 'StatefulWidget' || name == 'State') return 'stateful';
    if (name == 'StatelessWidget') return 'stateless';
    return null;
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hasFlutterUi =
        imports(file, 'package:flutter/') ||
        importsMaterial(file) ||
        importsCupertino(file) ||
        file.types.any((t) => _widgetTypes.contains(t.supertype));
    final hasScreenUtil =
        hasFlutterUi || imports(file, 'package:flutter_screenutil/');
    final hits = scanLines(file, [
      LineRule(
        group: _state_future_builder.category,
        rule: _state_future_builder.id,
        pattern: r'\b(FutureBuilder|StreamBuilder)\s*[<(]',
        fix: _state_future_builder.remediation,
      ),
      LineRule(
        group: _state_controller_in_build.category,
        rule: _state_controller_in_build.id,
        pattern: r'\b(TextEditingController|ScrollController|FocusNode|TabController|AnimationController)\s*\(',
        fix: _state_controller_in_build.remediation,
        inBuild: true,
      ),
      LineRule(
        group: _ux_screenutil.category,
        rule: _ux_screenutil.id,
        pattern: hasScreenUtil
            ? r'flutter_screenutil|\bScreenUtilInit\b|\.w\b|\.sp\b'
            : r'flutter_screenutil|\bScreenUtilInit\b',
        fix: _ux_screenutil.remediation,
        inStrings: true,
      ),
      LineRule(
        group: _ux_greeting.category,
        rule: _ux_greeting.id,
        pattern: 'Welcome back|Hello,\\s|Good (morning|evening)',
        fix: _ux_greeting.remediation,
        inStrings: true,
        caseSensitive: false,
      ),
      LineRule(
        group: _ux_media_query_size.category,
        rule: _ux_media_query_size.id,
        pattern: r'\bMediaQuery\.of\([^)]*\)\.size\b',
        fix: _ux_media_query_size.remediation,
      ),
      LineRule(
        group: _ux_emoji_icon.category,
        rule: _ux_emoji_icon.id,
        // Emoji blocks by code point. The analysis server's plugin runtime
        // rejects \p{Extended_Pictographic}, and ©, ® and ™ stay ordinary text.
        pattern:
            r'''\bText\(\s*['"][^'"]*[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]''',
        unicode: true,
        fix: _ux_emoji_icon.remediation,
        inStrings: true,
      ),
    ]);
    final syntax = _FlutterSyntax(file, hasFlutterUi: hasFlutterUi);
    file.unit.accept(syntax);
    hits.addAll(syntax.hits);
    for (final declaration
        in file.unit.declarations.whereType<ClassDeclaration>()) {
      final parent = declaration.extendsClause?.superclass.name.lexeme;
      if (parent == 'State' || parent == 'ConsumerState') {
        hits.addAll(
          _stateClassHits(file, declaration, hasFlutterUi: hasFlutterUi),
        );
      }
    }
    if (hasFlutterUi) {
      hits.addAll(_shellModalHits(file));
    }
    return hits;
  }
}

/// Scrollables whose `shrinkWrap` lays out every child to measure itself.
const _shrinkWrapScrollables = {
  'ListView',
  'GridView',
  'CustomScrollView',
  'ReorderableListView',
  'AnimatedList',
  'BoxScrollView',
  'ScrollView',
};

/// Variable names that hold a caught error or exception.
const _errorNames = {'e', 'err', 'error', 'exception'};

class _FlutterSyntax extends RecursiveAstVisitor<void> {
  _FlutterSyntax(this.file, {required this.hasFlutterUi});

  final ParsedFile file;
  final bool hasFlutterUi;
  final hits = <Hit>[];

  @override
  void visitNamedArgument(NamedArgument node) {
    final call = node.parent?.parent;
    final value = node.argumentExpression;
    if (node.name.lexeme == 'shrinkWrap' &&
        value is BooleanLiteral &&
        value.value) {
      final type = call == null ? null : invokedTypeName(call);
      if (_shrinkWrapScrollables.contains(type)) {
        hits.add(
          syntaxHit(
            file,
            node,
            group: _ux_shrink_wrap.category,
            rule: _ux_shrink_wrap.id,
            fix: _ux_shrink_wrap.remediation,
            evidence: '$type(shrinkWrap: true)',
          ),
        );
      }
    }
    super.visitNamedArgument(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (hasFlutterUi &&
        node.methodName.name == 'toString' &&
        node.argumentList.arguments.isEmpty &&
        _errorNames.contains(_lastName(node.target)) &&
        !guardedBy(node, 'kDebugMode')) {
      hits.add(
        syntaxHit(
          file,
          node,
          group: _ux_exception_string.category,
          rule: _ux_exception_string.id,
          fix: _ux_exception_string.remediation,
          evidence:
              '${node.target!.toSource()}.toString() outside a kDebugMode branch',
        ),
      );
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (hasFlutterUi && node.value.startsWith('Something went wrong')) {
      hits.add(
        syntaxHit(
          file,
          node,
          group: _ux_exception_string.category,
          rule: _ux_exception_string.id,
          fix: _ux_exception_string.remediation,
          evidence: 'generic error copy',
        ),
      );
    }
    super.visitSimpleStringLiteral(node);
  }
}

String? _lastName(Expression? target) => switch (target) {
  SimpleIdentifier(:final name) => name,
  PrefixedIdentifier(:final identifier) => identifier.name,
  PropertyAccess(:final propertyName) => propertyName.name,
  _ => null,
};

/// Rules about one `State` subclass, read from its syntax tree.
List<Hit> _stateClassHits(
  ParsedFile file,
  ClassDeclaration state, {
  required bool hasFlutterUi,
}) {
  final hits = <Hit>[];
  final calls = <MethodInvocation>[];
  final creations = <InstanceCreationExpression>[];
  state.accept(_Calls(calls, creations));
  final setStates = calls.where(
    (c) => c.target == null && c.methodName.name == 'setState',
  );
  if (setStates.isEmpty) return hits;

  if (hasFlutterUi) {
    // Per function body, in source order: a setState after an await must be
    // preceded by a `mounted` read since that await.
    for (final body in functionBodies(state)) {
      if (!body.isAsynchronous) continue;
      var awaited = false;
      var checked = false;
      for (final node in ownNodes(body)) {
        if (node is AwaitExpression) {
          awaited = true;
          checked = false;
        } else if (node is SimpleIdentifier && node.name == 'mounted') {
          checked = true;
        } else if (node is MethodInvocation &&
            node.target == null &&
            node.methodName.name == 'setState' &&
            awaited &&
            !checked) {
          hits.add(
            syntaxHit(
              file,
              node,
              group: _logic_await_setstate_without_mounted.category,
              rule: _logic_await_setstate_without_mounted.id,
              fix: _logic_await_setstate_without_mounted.remediation,
              evidence: 'setState after await with no mounted check since',
            ),
          );
        }
      }
    }
  }

  // A second owner: the widget reads an external store and also keeps
  // its own copy with setState.
  final owner = [
    for (final call in calls)
      if (_readsExternalOwner(call)) call.toSource().split('(').first,
    for (final call in [...calls, ...creations])
      if (invokedTypeName(call) == 'BlocBuilder') 'BlocBuilder',
  ].firstOrNull;
  if (owner != null) {
    hits.add(
      syntaxHit(
        file,
        state,
        group: _state_double_owner.category,
        rule: _state_double_owner.id,
        fix: _state_double_owner.remediation,
        evidence: 'setState plus $owner',
      ),
    );
  }
  return hits;
}

bool _readsExternalOwner(MethodInvocation call) {
  final target = call.target;
  if (target is! SimpleIdentifier) return false;
  return switch (call.methodName.name) {
    'watch' => target.name == 'ref' || target.name == 'context',
    'of' => target.name == 'Provider',
    _ => false,
  };
}

class _Calls extends RecursiveAstVisitor<void> {
  _Calls(this.calls, this.creations);

  final List<MethodInvocation> calls;
  final List<InstanceCreationExpression> creations;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    calls.add(node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    creations.add(node);
    super.visitInstanceCreationExpression(node);
  }
}

const _modalFunctions = {'showDialog', 'showModalBottomSheet'};
const _appWidgets = {'MaterialApp', 'CupertinoApp', 'WidgetsApp'};

List<Hit> _shellModalHits(ParsedFile file) {
  final hits = <Hit>[];
  final builderClasses = _classesMountedInAppBuilder(file.unit);
  final seen = <int>{};

  // 1. Flag direct showDialog / showModalBottomSheet inside MaterialApp.builder callbacks.
  final builderVisitor = _AppBuilderModalVisitor(file, hits, seen);
  file.unit.accept(builderVisitor);

  // 2. Flag calls inside shell classes (named *Shell / _*ShellState, or mounted in MaterialApp.builder).
  for (final decl in file.unit.declarations.whereType<ClassDeclaration>()) {
    if (!_isShellClass(decl, builderClasses)) continue;
    for (final body in functionBodies(decl)) {
      _scanBodyForUnsafeModal(file, body, hits, seen);
    }
  }
  return hits;
}

Set<String> _classesMountedInAppBuilder(CompilationUnit unit) {
  final names = <String>{};
  final visitor = _AppBuilderClassCollector(names);
  unit.accept(visitor);
  return names;
}

class _AppBuilderClassCollector extends RecursiveAstVisitor<void> {
  _AppBuilderClassCollector(this.names);

  final Set<String> names;

  @override
  void visitNamedArgument(NamedArgument node) {
    if (node.name.lexeme == 'builder' &&
        _isAppWidgetCall(node.parent?.parent)) {
      final inner = _AppBuilderTypeVisitor(names);
      node.argumentExpression.accept(inner);
    }
    super.visitNamedArgument(node);
  }
}

class _AppBuilderTypeVisitor extends RecursiveAstVisitor<void> {
  _AppBuilderTypeVisitor(this.names);

  final Set<String> names;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = invokedTypeName(node);
    if (name != null) names.add(name);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = invokedTypeName(node);
    if (name != null) names.add(name);
    super.visitMethodInvocation(node);
  }
}

class _AppBuilderModalVisitor extends RecursiveAstVisitor<void> {
  _AppBuilderModalVisitor(this.file, this.hits, this.seen);

  final ParsedFile file;
  final List<Hit> hits;
  final Set<int> seen;

  @override
  void visitNamedArgument(NamedArgument node) {
    if (node.name.lexeme == 'builder' &&
        _isAppWidgetCall(node.parent?.parent)) {
      final expr = node.argumentExpression;
      if (expr is FunctionExpression) {
        _scanBodyForUnsafeModal(file, expr.body, hits, seen);
      }
    }
    super.visitNamedArgument(node);
  }
}

bool _isAppWidgetCall(AstNode? call) {
  if (call == null) return false;
  final type = invokedTypeName(call);
  if (type != null && _appWidgets.contains(type)) return true;
  if (call is MethodInvocation) {
    final targetName = _lastName(call.target);
    if (targetName != null && _appWidgets.contains(targetName)) return true;
  }
  return false;
}

bool _isShellClass(ClassDeclaration decl, Set<String> builderClasses) {
  final className = decl.namePart.typeName.lexeme;
  if (builderClasses.contains(className) || _looksLikeShellName(className)) {
    return true;
  }
  final superType = decl.extendsClause?.superclass;
  final superName = superType?.name.lexeme;
  if (superName == 'State' || superName == 'ConsumerState') {
    final typeArgs = superType?.typeArguments?.arguments;
    if (typeArgs != null && typeArgs.isNotEmpty) {
      final widgetName = typeArgs.first.toSource().split('<').first.trim();
      if (builderClasses.contains(widgetName) ||
          _looksLikeShellName(widgetName)) {
        return true;
      }
    }
  }
  return false;
}

bool _looksLikeShellName(String name) {
  final stripped = name.startsWith('_') ? name.substring(1) : name;
  return stripped.endsWith('Shell') || stripped.endsWith('ShellState');
}

void _scanBodyForUnsafeModal(
  ParsedFile file,
  FunctionBody body,
  List<Hit> hits,
  Set<int> seen,
) {
  final source = body.toSource();
  final hasGuard =
      source.contains('Navigator.maybeOf(') ||
      source.contains('navigatorKey?.currentContext') ||
      source.contains('navigatorKey.currentContext');
  for (final node in ownNodes(body)) {
    if (node is! MethodInvocation) continue;
    if (node.target != null ||
        !_modalFunctions.contains(node.methodName.name)) {
      continue;
    }
    final ctxExpr = _contextArgument(node);
    if (ctxExpr == null || !_isBareContext(ctxExpr)) continue;
    if (hasGuard) continue;
    if (!seen.add(node.offset)) continue;
    hits.add(
      syntaxHit(
        file,
        node,
        group: _logic_shell_modal_above_navigator.category,
        rule: _logic_shell_modal_above_navigator.id,
        fix: _logic_shell_modal_above_navigator.remediation,
        evidence:
            '${node.methodName.name}(context: context) inside shell above Navigator',
      ),
    );
  }
}

Expression? _contextArgument(MethodInvocation call) {
  for (final arg in call.argumentList.arguments) {
    if (arg is NamedArgument && arg.name.lexeme == 'context') {
      return arg.argumentExpression;
    }
  }
  return null;
}

bool _isBareContext(Expression expr) {
  if (expr is SimpleIdentifier && expr.name == 'context') return true;
  if (expr is PropertyAccess &&
      expr.target is ThisExpression &&
      expr.propertyName.name == 'context') {
    return true;
  }
  return false;
}

const _widgetTypes = {
  'State',
  'StatefulWidget',
  'StatelessWidget',
  'ConsumerWidget',
  'ConsumerStatefulWidget',
  'ConsumerState',
  'HookWidget',
  'HookConsumerWidget',
  'StatefulHookWidget',
  'StatefulHookConsumerWidget',
};

final _state_future_builder = RuleDefinition(
  id: 'state.future_builder',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation:
      'The screen mode is a sealed union on an owner, not a builder widget.',
);

final _state_controller_in_build = RuleDefinition(
  id: 'state.controller_in_build',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Create it in initState and dispose it. A build method that constructs it leaks and resets the cursor.',
);

final _ux_screenutil = RuleDefinition(
  id: 'ux.screenutil',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.',
);

final _ux_shrink_wrap = RuleDefinition(
  id: 'ux.shrink_wrap',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'Give the list a bounded viewport. shrinkWrap is an overflow hack, not a layout.',
);

final _ux_greeting = RuleDefinition(
  id: 'ux.greeting',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'The title is the page or the period.',
);

final _ux_exception_string = RuleDefinition(
  id: 'ux.exception_string',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'One sentence the person can act on, plus a retry. Never the exception text.',
);

final _ux_media_query_size = RuleDefinition(
  id: 'ux.media_query_size',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Use the constraint you were given, or MediaQuery.sizeOf when size is really the input.',
);

final _ux_emoji_icon = RuleDefinition(
  id: 'ux.emoji_icon',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Emoji is not an icon. Use the one icon family, or none.',
);

final _logic_await_setstate_without_mounted = RuleDefinition(
  id: 'logic.await_setstate_without_mounted',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'After every await, return if the state is not mounted, then setState the next subtype.',
);

final _logic_shell_modal_above_navigator = RuleDefinition(
  id: 'logic.shell_modal_above_navigator',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'Resolve a Navigator descendant context (Navigator.maybeOf(context)?.context ?? navigatorKey?.currentContext) before calling showDialog or showModalBottomSheet in a shell above Navigator.',
);

final _state_double_owner = RuleDefinition(
  id: 'state.double_owner',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.syntax,
  remediation: 'One owner. The notifier, bloc, cubit, or ChangeNotifier holds the union. The widget does not also setState a copy of it.',
);
