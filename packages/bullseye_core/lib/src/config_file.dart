import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import 'ignore.dart';

const configYamlName = 'bullseye.yaml';
const configJsonName = 'bullseye.json';
const bullseyeIgnoreName = '.bullseyeignore';
const gitignoreName = '.gitignore';

/// Reads `<dir>/bullseye.yaml`, or the deprecated `<dir>/bullseye.json`.
///
/// Returns null when neither exists. Both present, links, non-regular files,
/// oversize files and malformed documents throw rather than being skipped.
Map<String, Object?>? readConfigMap(String dir) {
  final yamlPath = '$dir/$configYamlName';
  final jsonPath = '$dir/$configJsonName';
  final yamlKind = FileSystemEntity.typeSync(yamlPath, followLinks: false);
  final jsonKind = FileSystemEntity.typeSync(jsonPath, followLinks: false);
  final hasYaml = yamlKind != FileSystemEntityType.notFound;
  final hasJson = jsonKind != FileSystemEntityType.notFound;
  if (hasYaml && hasJson) {
    throw const FormatException(
      'Both bullseye.yaml and bullseye.json exist; remove bullseye.json',
    );
  }
  if (!hasYaml && !hasJson) return null;
  final name = hasYaml ? configYamlName : configJsonName;
  final text = readRegularFile(hasYaml ? yamlPath : jsonPath, name);
  final Object? decoded;
  if (hasYaml) {
    decoded = text.trim().isEmpty
        ? const <String, Object?>{}
        : _plain(loadYaml(text));
  } else {
    decoded = jsonDecode(text);
  }
  if (decoded is! Map || decoded.keys.any((k) => k is! String)) {
    throw FormatException('Invalid Bullseye policy in $name');
  }
  return Map<String, Object?>.from(decoded);
}

/// Reads a bounded, regular (not linked) text file.
String readRegularFile(String path, String label) {
  if (FileSystemEntity.typeSync(path, followLinks: false) !=
      FileSystemEntityType.file) {
    throw FormatException('$label must be a regular file');
  }
  final file = File(path);
  if (file.lengthSync() > maxIgnoreFileBytes) {
    throw FormatException('$label exceeds $maxIgnoreFileBytes bytes');
  }
  return file.readAsStringSync();
}

Object? _plain(Object? node) => switch (node) {
  YamlMap() => {for (final e in node.entries) e.key: _plain(e.value)},
  YamlList() => [for (final e in node) _plain(e)],
  _ => node,
};
