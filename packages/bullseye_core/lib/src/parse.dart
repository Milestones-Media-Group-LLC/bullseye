import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

import 'model.dart';

/// Syntax-only analysis: does not require a Flutter SDK or resolved dependencies.
ParsedFile parseDart(String path, String source) {
  final result = parseString(content: source, path: path, throwIfDiagnostics: false);
  final types = <TypeDecl>[];
  final visitor = _References();
  result.unit.accept(visitor);
  int line(int offset) => result.lineInfo.getLocation(offset).lineNumber;
  String nameOf(NamedType type) {
    final prefix = type.importPrefix?.name.lexeme;
    final raw = prefix == null ? type.name.lexeme : '$prefix.${type.name.lexeme}';
    return raw.split('.').last;
  }

  void add({
    required String name,
    required String kind,
    required Declaration declaration,
    List<ClassMember> members = const [],
    NamedType? parent,
    Iterable<NamedType> mixins = const [],
    Iterable<NamedType> interfaces = const [],
  }) {
    final modifiers = <String>[];
    var token = declaration.beginToken;
    while (token.offset < declaration.end && token.lexeme != name) {
      if (const {'sealed', 'base', 'final', 'interface', 'abstract', 'mixin'}
          .contains(token.lexeme)) {
        modifiers.add(token.lexeme);
      }
      if (token.lexeme == '{' || token.next == null) break;
      token = token.next!;
    }
    types.add(TypeDecl(
      file: path,
      name: name,
      kind: kind,
      modifiers: modifiers,
      supertype: parent == null ? null : nameOf(parent),
      mixins: mixins.map(nameOf).toList(),
      interfaces: interfaces.map(nameOf).toList(),
      line: line(declaration.offset),
      methods: members.whereType<MethodDeclaration>().map((m) => m.name.lexeme).toList(),
    ));
  }

  for (final declaration in result.unit.declarations) {
    if (declaration is ClassDeclaration) {
      add(
        name: declaration.namePart.typeName.lexeme,
        kind: 'class',
        declaration: declaration,
        members: declaration.body.members,
        parent: declaration.extendsClause?.superclass,
        mixins: declaration.withClause?.mixinTypes ?? const [],
        interfaces: declaration.implementsClause?.interfaces ?? const [],
      );
    } else if (declaration is MixinDeclaration) {
      add(
        name: declaration.name.lexeme,
        kind: 'mixin',
        declaration: declaration,
        members: declaration.body.members,
        interfaces: declaration.implementsClause?.interfaces ?? const [],
      );
    } else if (declaration is EnumDeclaration) {
      add(
        name: declaration.namePart.typeName.lexeme,
        kind: 'enum',
        declaration: declaration,
        members: declaration.body.members,
        mixins: declaration.withClause?.mixinTypes ?? const [],
        interfaces: declaration.implementsClause?.interfaces ?? const [],
      );
    } else if (declaration is ExtensionDeclaration && declaration.name != null) {
      add(name: declaration.name!.lexeme, kind: 'extension', declaration: declaration,
          members: declaration.body.members);
    }
  }
  return ParsedFile(
    path: path,
    imports: [
      for (final directive in result.unit.directives)
        if (directive is NamespaceDirective && directive.uri.stringValue != null)
          directive.uri.stringValue!,
    ],
    types: types,
    buildSpans: [
      for (final method in visitor.builds)
        Span(line(method.offset), line(method.end > method.offset ? method.end - 1 : method.end)),
    ],
    source: source,
    identifiers: visitor.names,
    syntaxErrorCount: result.errors.length,
  );
}

/// Builds a [ParsedFile] from an already-parsed [CompilationUnit] and [LineInfo].
///
/// Used by the analyzer adapter to avoid a second `parseString` call.
/// Falls back to [parseDart] when the unit is unavailable.
ParsedFile parseFromUnit({
  required String path,
  required String source,
  required CompilationUnit unit,
  required LineInfo lineInfo,
  int syntaxErrorCount = 0,
}) {
  final types = <TypeDecl>[];
  final visitor = _References();
  unit.accept(visitor);
  int line(int offset) => lineInfo.getLocation(offset).lineNumber;
  String nameOf(NamedType type) {
    final prefix = type.importPrefix?.name.lexeme;
    final raw = prefix == null ? type.name.lexeme : '$prefix.${type.name.lexeme}';
    return raw.split('.').last;
  }

  void add({
    required String name,
    required String kind,
    required Declaration declaration,
    List<ClassMember> members = const [],
    NamedType? parent,
    Iterable<NamedType> mixins = const [],
    Iterable<NamedType> interfaces = const [],
  }) {
    final modifiers = <String>[];
    var token = declaration.beginToken;
    while (token.offset < declaration.end && token.lexeme != name) {
      if (const {'sealed', 'base', 'final', 'interface', 'abstract', 'mixin'}
          .contains(token.lexeme)) {
        modifiers.add(token.lexeme);
      }
      if (token.lexeme == '{' || token.next == null) break;
      token = token.next!;
    }
    types.add(TypeDecl(
      file: path,
      name: name,
      kind: kind,
      modifiers: modifiers,
      supertype: parent == null ? null : nameOf(parent),
      mixins: mixins.map(nameOf).toList(),
      interfaces: interfaces.map(nameOf).toList(),
      line: line(declaration.offset),
      methods: members.whereType<MethodDeclaration>().map((m) => m.name.lexeme).toList(),
    ));
  }

  for (final declaration in unit.declarations) {
    if (declaration is ClassDeclaration) {
      add(
        name: declaration.namePart.typeName.lexeme,
        kind: 'class',
        declaration: declaration,
        members: declaration.body.members,
        parent: declaration.extendsClause?.superclass,
        mixins: declaration.withClause?.mixinTypes ?? const [],
        interfaces: declaration.implementsClause?.interfaces ?? const [],
      );
    } else if (declaration is MixinDeclaration) {
      add(
        name: declaration.name.lexeme,
        kind: 'mixin',
        declaration: declaration,
        members: declaration.body.members,
        interfaces: declaration.implementsClause?.interfaces ?? const [],
      );
    } else if (declaration is EnumDeclaration) {
      add(
        name: declaration.namePart.typeName.lexeme,
        kind: 'enum',
        declaration: declaration,
        members: declaration.body.members,
        mixins: declaration.withClause?.mixinTypes ?? const [],
        interfaces: declaration.implementsClause?.interfaces ?? const [],
      );
    } else if (declaration is ExtensionDeclaration && declaration.name != null) {
      add(name: declaration.name!.lexeme, kind: 'extension', declaration: declaration,
          members: declaration.body.members);
    }
  }
  return ParsedFile(
    path: path,
    imports: [
      for (final directive in unit.directives)
        if (directive is NamespaceDirective && directive.uri.stringValue != null)
          directive.uri.stringValue!,
    ],
    types: types,
    buildSpans: [
      for (final method in visitor.builds)
        Span(line(method.offset), line(method.end > method.offset ? method.end - 1 : method.end)),
    ],
    source: source,
    identifiers: visitor.names,
    syntaxErrorCount: syntaxErrorCount,
  );
}

class _References extends RecursiveAstVisitor<void> {
  final names = <String>{};
  final builds = <MethodDeclaration>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    names.add(node.token.lexeme);
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitNamedType(NamedType node) {
    names.add(node.name.lexeme);
    super.visitNamedType(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.lexeme == 'build') builds.add(node);
    super.visitMethodDeclaration(node);
  }
}
