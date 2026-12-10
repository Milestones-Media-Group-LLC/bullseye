import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'model.dart';

/// A finding observed in the syntax tree rather than matched by a pattern.
Hit syntaxHit(
  ParsedFile file,
  AstNode node, {
  required String group,
  required String rule,
  required String fix,
  required String evidence,
}) => Hit(
  group: group,
  rule: rule,
  file: file.path,
  line: file.lineOf(node.offset),
  fix: fix,
  confidence: Confidence.syntactic,
  evidence: 'syntax: $evidence',
);

/// The class a call constructs or calls a static member on, by name:
/// `ListView(...)`, `new ListView(...)`, `ListView.builder(...)`, and
/// `BlocBuilder<A, B>(...)` all give the class name. Unresolved, so a local
/// function with a capitalized name also matches.
String? invokedTypeName(AstNode node) {
  switch (node) {
    case InstanceCreationExpression(:final constructorName):
      return constructorName.type.name.lexeme;
    case MethodInvocation(target: null, :final methodName) when _capitalized(methodName.name):
      return methodName.name;
    case MethodInvocation(target: SimpleIdentifier(:final name)) when _capitalized(name):
      return name;
  }
  return null;
}

/// The named argument [name] of a constructor or method call, if present.
Expression? namedArgument(AstNode call, String name) {
  final arguments = switch (call) {
    InstanceCreationExpression(:final argumentList) => argumentList,
    MethodInvocation(:final argumentList) => argumentList,
    _ => null,
  };
  for (final argument in arguments?.arguments ?? const <Argument>[]) {
    if (argument is NamedArgument && argument.name.lexeme == name) return argument.argumentExpression;
  }
  return null;
}

/// Whether [node] only runs when [flag] (such as `kDebugMode`) is true: it
/// sits in the then-branch of an `if`, collection `if`, or `?:` whose
/// condition reads [flag] without negating it.
bool guardedBy(AstNode node, String flag) {
  AstNode child = node;
  for (var parent = node.parent; parent != null; child = parent, parent = parent.parent) {
    final guarded = switch (parent) {
      IfStatement(:final expression, :final thenStatement) =>
        identical(child, thenStatement) && _reads(expression, flag),
      IfElement(:final expression, :final thenElement) =>
        identical(child, thenElement) && _reads(expression, flag),
      ConditionalExpression(:final condition, :final thenExpression) =>
        identical(child, thenExpression) && _reads(condition, flag),
      _ => false,
    };
    if (guarded) return true;
  }
  return false;
}

/// The bodies of every function, method, and closure under [node],
/// including [node] itself when it is a function body.
List<FunctionBody> functionBodies(AstNode node) {
  final collector = _Bodies();
  node.accept(collector);
  return collector.bodies;
}

/// Nodes in [body] in source order, excluding nested closures, which have
/// their own bodies and their own timing.
List<AstNode> ownNodes(FunctionBody body) {
  final collector = _Own(body);
  body.accept(collector);
  return collector.nodes;
}

bool _capitalized(String name) {
  final first = name.startsWith('_') ? (name.length > 1 ? name[1] : '') : name[0];
  return first.isNotEmpty && first.toUpperCase() == first && first.toLowerCase() != first;
}

bool _reads(Expression condition, String flag) {
  final finder = _FlagReader(flag);
  condition.accept(finder);
  return finder.found;
}

class _FlagReader extends RecursiveAstVisitor<void> {
  _FlagReader(this.flag);

  final String flag;
  var found = false;

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if (node.operator.lexeme == '!') return;
    super.visitPrefixExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == flag) found = true;
  }
}

class _Bodies extends RecursiveAstVisitor<void> {
  final bodies = <FunctionBody>[];

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {
    bodies.add(node);
    super.visitBlockFunctionBody(node);
  }

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    bodies.add(node);
    super.visitExpressionFunctionBody(node);
  }
}

class _Own extends GeneralizingAstVisitor<void> {
  _Own(this.root);

  final FunctionBody root;
  final nodes = <AstNode>[];

  @override
  void visitNode(AstNode node) {
    if (node is FunctionBody && !identical(node, root)) return;
    nodes.add(node);
    super.visitNode(node);
  }
}
