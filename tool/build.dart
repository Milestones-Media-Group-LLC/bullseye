import 'dart:io';

/// `dart run tool/build.dart` from the workspace root.
/// Regenerates the plugin registry, then compiles the CLI and the MCP server.
Future<void> main() async {
  final dart = Platform.resolvedExecutable;
  final generated = await Process.run(dart, [
    'run',
    'build_runner',
    'build',
    '--delete-conflicting-outputs',
  ], workingDirectory: 'packages/bullseye_cli');
  stdout.write(generated.stdout);
  stderr.write(generated.stderr);
  if (generated.exitCode != 0) exit(generated.exitCode);

  Directory('build').createSync(recursive: true);
  const targets = [
    ['packages/bullseye_cli/bin/bullseye.dart', 'build/bullseye'],
    ['packages/bullseye_mcp/bin/bullseye_mcp.dart', 'build/bullseye-mcp'],
  ];
  for (final target in targets) {
    // Compile beside the target and rename over it: a running MCP server
    // holds the old executable open, which blocks writing to it in place.
    final temporary = '${target[1]}.tmp';
    final result = await Process.run(dart, [
      'compile',
      'exe',
      target[0],
      '-o',
      temporary,
    ]);
    stdout.write(result.stdout);
    stderr.write(result.stderr);
    if (result.exitCode != 0) exit(result.exitCode);
    File(temporary).renameSync(target[1]);
  }
  stdout.writeln('built build/bullseye and build/bullseye-mcp');
}
