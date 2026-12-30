// ignore_for_file: non_constant_identifier_names

import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = MelosPlugin();

class MelosPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _melos_flutter_import_in_dart_package,
  ];

  const MelosPlugin() : super(id: 'melos', advice: '');

  @override
  List<Hit> scanWorkspace(Directory root, List<ParsedFile> files) {
    final melos = File('${root.path}/melos.yaml');
    if (FileSystemEntity.typeSync(melos.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return const [];
    }
    final hits = <Hit>[];
    for (final member in _members(root, melos.readAsStringSync())) {
      final pubspecFile = File('${member.path}/pubspec.yaml');
      if (FileSystemEntity.typeSync(pubspecFile.path, followLinks: false) !=
          FileSystemEntityType.file) {
        continue;
      }
      final pubspec = pubspecFile.readAsStringSync();
      final usesFlutterSdk = pubspec.contains('sdk: flutter');
      if (usesFlutterSdk) continue;
      final imported = files.any((file) {
        final prefix = _relative(root, member);
        return file.path.startsWith(prefix) &&
            file.imports.any((uri) => uri.startsWith('package:flutter/'));
      });
      if (!imported) continue;
      hits.add(
        Hit(
          group: _melos_flutter_import_in_dart_package.category,
          rule: _melos_flutter_import_in_dart_package.id,
          file: _relative(root, member),
          line: 1,
          fix: _melos_flutter_import_in_dart_package.remediation,
        ),
      );
    }
    return hits;
  }
}

Iterable<Directory> _members(Directory root, String melos) sync* {
  final globs = RegExp(
    r'^\s+-\s+(\S+)',
    multiLine: true,
  ).allMatches(melos).map((match) => match.group(1)!);
  for (final glob in globs) {
    final base = glob.split('*').first.replaceAll(RegExp(r'/$'), '');
    if (base.startsWith('/') ||
        base.contains('\\') ||
        base.split('/').contains('..') ||
        base.contains(':')) {
      continue;
    }
    var dir = root;
    var safe = true;
    for (final part
        in base.split('/').where((part) => part.isNotEmpty && part != '.')) {
      dir = Directory('${dir.path}/$part');
      if (FileSystemEntity.typeSync(dir.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        safe = false;
        break;
      }
    }
    if (!safe) continue;
    if (File('${dir.path}/pubspec.yaml').existsSync() &&
        dir.path != root.path) {
      yield dir;
    }
    for (final entity
        in dir
            .listSync(recursive: true, followLinks: false)
            .whereType<Directory>()) {
      if (entity.path.contains('.dart_tool')) continue;
      if (File('${entity.path}/pubspec.yaml').existsSync()) yield entity;
    }
  }
}

String _relative(Directory root, Directory dir) {
  final rootPath = root.absolute.path.endsWith('/')
      ? root.absolute.path
      : '${root.absolute.path}/';
  final path = dir.absolute.path;
  final relative = path.startsWith(rootPath)
      ? path.substring(rootPath.length)
      : path;
  return relative.endsWith('/') ? relative : '$relative/';
}

final _melos_flutter_import_in_dart_package = RuleDefinition(
  id: 'melos.flutter_import_in_dart_package',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.workspace,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'This Melos package does not depend on the Flutter SDK, but it imports package:flutter. Move the widget into a Flutter package.',
);
