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
    case MethodInvocation(target: null, :final methodName)
        when _capitalized(methodName.name):
      return methodName.name;
    case MethodInvocation(target: SimpleIdentifier(:final name))
        when _capitalized(name):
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
    if (argument is NamedArgument && argument.name.lexeme == name) {
      return argument.argumentExpression;
    }
  }
  return null;
}

/// Whether [node] only runs when [flag] (such as `kDebugMode`) is true: it
/// sits in the then-branch of an `if`, collection `if`, or `?:` whose
/// condition reads [flag] without negating it.
bool guardedBy(AstNode node, String flag) {
  AstNode child = node;
  for (
    var parent = node.parent;
    parent != null;
    child = parent, parent = parent.parent
  ) {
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

/// A single field variable declared on a [ClassDeclaration].
class ClassField {
  const ClassField({required this.declaration, required this.variable});

  final FieldDeclaration declaration;
  final VariableDeclaration variable;

  String get name => variable.name.lexeme;
  TypeAnnotation? get type => declaration.fields.type;
  bool get isStatic => declaration.isStatic;
  bool get isConst => declaration.fields.isConst;
  bool get isFinal => declaration.fields.isFinal;
  bool get isLate => declaration.fields.isLate;
  bool get isBoolean => isBooleanField(declaration, variable);
  bool get isNullable => isNullableType(type);
  String? get typeName => typeAnnotationName(type);
}

/// Field variables declared directly on [node].
///
/// Static fields are omitted unless [includeStatic] is true.
List<ClassField> classFields(
  ClassDeclaration node, {
  bool includeStatic = false,
}) => [
  for (final member in node.body.members)
    if (member is FieldDeclaration && (includeStatic || !member.isStatic))
      for (final variable in member.fields.variables)
        ClassField(declaration: member, variable: variable),
];

/// Whether [variable] in [declaration] has an explicit `bool` type annotation
/// or an inferred boolean literal initializer (e.g. `var _loading = false`).
bool isBooleanField(
  FieldDeclaration declaration,
  VariableDeclaration variable,
) {
  final type = declaration.fields.type;
  if (type != null) return typeAnnotationName(type) == 'bool';
  return variable.initializer is BooleanLiteral;
}

/// Whether [type] carries a nullable `?` suffix.
bool isNullableType(TypeAnnotation? type) => type?.question != null;

/// The simple type name of [type] when it is a [NamedType], or null otherwise.
String? typeAnnotationName(TypeAnnotation? type) =>
    type is NamedType ? type.name.lexeme : null;

/// The class modifiers declared on [node] (e.g. `sealed`, `final`, `abstract`).
Set<String> classModifiers(ClassDeclaration node) => {
  if (node.abstractKeyword != null) 'abstract',
  if (node.baseKeyword != null) 'base',
  if (node.finalKeyword != null) 'final',
  if (node.interfaceKeyword != null) 'interface',
  if (node.mixinKeyword != null) 'mixin',
  if (node.sealedKeyword != null) 'sealed',
};

/// Whether [node] is declared `sealed`.
bool isSealedClass(ClassDeclaration node) => node.sealedKeyword != null;

/// Names of all `sealed` classes declared in [unit].
Set<String> sealedTypeNames(CompilationUnit unit) => {
  for (final declaration in unit.declarations)
    if (declaration is ClassDeclaration && isSealedClass(declaration))
      declaration.namePart.typeName.lexeme,
};

/// Whether [node] directly extends, implements, or mixes in a type in
/// [sealedNames].
bool isSealedSubtype(ClassDeclaration node, Set<String> sealedNames) {
  if (sealedNames.isEmpty) return false;
  final superclass = superclassName(node);
  if (superclass != null && sealedNames.contains(superclass)) return true;
  final interfaces = node.implementsClause?.interfaces ?? const <NamedType>[];
  if (interfaces.any((type) => sealedNames.contains(type.name.lexeme))) {
    return true;
  }
  final mixins = node.withClause?.mixinTypes ?? const <NamedType>[];
  return mixins.any((type) => sealedNames.contains(type.name.lexeme));
}

/// The simple name of [node]'s superclass, or null if it has no `extends` clause.
String? superclassName(ClassDeclaration node) =>
    node.extendsClause?.superclass.name.lexeme;

bool _capitalized(String name) {
  final first = name.startsWith('_')
      ? (name.length > 1 ? name[1] : '')
      : name[0];
  return first.isNotEmpty &&
      first.toUpperCase() == first &&
      first.toLowerCase() != first;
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
