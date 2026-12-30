import 'dart:io';

import 'package:yaml/yaml.dart';

/// Resolves a Dart file to the dependency names declared by the nearest
/// `pubspec.yaml` at or above its directory, so domain rules can run only in
/// packages that depend on their tool. Caches one lookup per directory.
final class PackageDependencies {
  PackageDependencies({this.stopAt});

  /// Directory the upward search does not go above, such as the scanned root.
  final String? stopAt;

  final _byDirectory = <String, Set<String>?>{};

  /// Dependencies and dev_dependencies of the nearest pubspec above the
  /// absolute [filePath], or null when there is none or it cannot be read.
  Set<String>? forFile(String filePath) =>
      _forDirectory(File(filePath).parent.absolute.path);

  Set<String>? _forDirectory(String directory) {
    if (_byDirectory.containsKey(directory)) return _byDirectory[directory];
    final pubspec = File('$directory${Platform.pathSeparator}pubspec.yaml');
    final Set<String>? found;
    if (FileSystemEntity.typeSync(pubspec.path, followLinks: false) ==
        FileSystemEntityType.file) {
      found = _read(pubspec);
    } else {
      final parent = Directory(directory).parent.path;
      final atStop = stopAt != null && _same(directory, stopAt!);
      found = atStop || parent == directory ? null : _forDirectory(parent);
    }
    return _byDirectory[directory] = found;
  }

  static Set<String>? _read(File pubspec) {
    try {
      final yaml = loadYaml(pubspec.readAsStringSync());
      if (yaml is! YamlMap) return null;
      return {
        for (final section in const ['dependencies', 'dev_dependencies'])
          if (yaml[section] case final YamlMap deps)
            ...deps.keys.whereType<String>(),
      };
    } on Object {
      return null;
    }
  }

  static bool _same(String a, String b) =>
      Directory(a).absolute.uri.normalizePath() ==
      Directory(b).absolute.uri.normalizePath();
}
