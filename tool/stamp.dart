import 'dart:io';

/// Melos bootstrap hook. Records which packages the workspace linked.
void main() {
  final packages =
      Directory('packages')
          .listSync()
          .whereType<Directory>()
          .map(
            (dir) => dir.uri.pathSegments.where((part) => part.isNotEmpty).last,
          )
          .toList()
        ..sort();
  Directory('.bullseye').createSync();
  File('.bullseye/workspace.txt').writeAsStringSync('${packages.join('\n')}\n');
  stdout.writeln('bullseye workspace: ${packages.join(', ')}');
}
