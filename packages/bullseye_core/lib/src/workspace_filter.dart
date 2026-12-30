import 'dart:io';

import 'config_file.dart';
import 'ignore.dart';

/// Single source of truth for which workspace files Bullseye analyzes.
///
/// Used by the CLI/MCP workspace scan and by the analyzer plugin so the
/// surfaces cannot disagree. Layers, later wins for negation:
///   1. non-overridable floor: [skippedDirectories], non-`.dart`, `*.g.dart`
///   2. root `.gitignore` (unless `useGitignore: false`)
///   3. root `.bullseyeignore`
///   4. `exclude` globs from the root `bullseye.yaml`/`bullseye.json`
final class WorkspaceFileFilter {
  const WorkspaceFileFilter._(this._rules);

  static const skippedDirectories = {
    '.dart_tool',
    'build',
    '.bullseye',
    '.unslop',
    '.git',
    'node_modules',
    'vendor',
  };

  /// Floor only. Used when no trusted workspace root is available.
  static const floorOnly = WorkspaceFileFilter._(IgnoreRules.empty);

  /// [root] must be a real directory. Throws [FormatException],
  /// [IgnoreFormatException] or [FileSystemException] on invalid inputs.
  factory WorkspaceFileFilter.load(Directory root) {
    if (FileSystemEntity.typeSync(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Policy root must be a real directory');
    }
    final config = readConfigMap(root.path) ?? const <String, Object?>{};
    final useGitignore = config['useGitignore'] ?? true;
    if (useGitignore is! bool) {
      throw const FormatException('useGitignore must be a boolean');
    }
    final exclude = config['exclude'] ?? const <Object?>[];
    if (exclude is! List || exclude.any((e) => e is! String)) {
      throw const FormatException('exclude must be a list of strings');
    }
    var rules = IgnoreRules.empty;
    if (useGitignore) {
      rules = rules.followedBy(_readIgnoreFile(root, gitignoreName));
    }
    rules = rules
        .followedBy(_readIgnoreFile(root, bullseyeIgnoreName))
        .followedBy(IgnoreRules.parse(exclude.join('\n'), origin: 'exclude'));
    return WorkspaceFileFilter._(rules);
  }

  final IgnoreRules _rules;

  bool excludesDirectory(String relative) {
    final name = relative.split('/').last;
    return skippedDirectories.contains(name) ||
        _rules.ignores(relative, isDir: true);
  }

  /// [relative] is root-relative with `/` separators.
  bool includesFile(String relative) {
    final parts = relative.split('/');
    final name = parts.last;
    if (!name.endsWith('.dart') || name.endsWith('.g.dart')) return false;
    if (parts.take(parts.length - 1).any(skippedDirectories.contains)) {
      return false;
    }
    return !_rules.ignores(relative, isDir: false);
  }
}

IgnoreRules _readIgnoreFile(Directory root, String name) {
  final path = '${root.path}/$name';
  if (FileSystemEntity.typeSync(path, followLinks: false) ==
      FileSystemEntityType.notFound) {
    return IgnoreRules.empty;
  }
  return IgnoreRules.parse(readRegularFile(path, name), origin: name);
}
