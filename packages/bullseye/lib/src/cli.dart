import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';

import 'generated/registry.g.dart';

const usage = '''
bullseye map [dir]       write .bullseye/graph.json, brief.md, scan.md
bullseye brief [dir]     print the brief
bullseye query <type> [dir]
bullseye analyze [file]  collapse dart analyze --format=machine
bullseye test [file]     collapse dart test --reporter json

Pass - or omit the file to read stdin for analyze and test.
''';

int runCli(List<String> args, {String? stdinText, void Function(String line)? write}) {
  final out = write ?? stdout.writeln;
  if (args.isEmpty || args.first == 'help' || args.first == '--help') {
    out(usage.trimRight());
    return args.isEmpty ? 64 : 0;
  }
  switch (args.first) {
    case 'map':
      final dir = Directory(args.length > 1 ? args[1] : '.');
      final project = mapDirectory(dir, plugins: bullseyePlugins);
      writeMap(dir, project);
      out(mapSummary(project));
      return 0;
    case 'brief':
      final file = File('${args.length > 1 ? args[1] : '.'}/$outDirName/brief.md');
      if (!file.existsSync()) {
        out('No brief. Run `bullseye map` first.');
        return 1;
      }
      out(file.readAsStringSync().trimRight());
      return 0;
    case 'query':
      if (args.length < 2) {
        out('bullseye query <type> [dir]');
        return 64;
      }
      final dir = args.length > 2 ? args[2] : '.';
      final file = File('$dir/$outDirName/graph.json');
      if (!file.existsSync()) {
        out('No graph. Run `bullseye map` first.');
        return 1;
      }
      out(queryGraph(loadGraph(file), args[1]));
      return 0;
    case 'analyze':
      out(summarizeAnalyze(_input(args, stdinText)));
      return 0;
    case 'test':
      out(summarizeTests(_input(args, stdinText)));
      return 0;
    default:
      out(usage.trimRight());
      return 64;
  }
}

String _input(List<String> args, String? stdinText) {
  if (args.length < 2 || args[1] == '-') return stdinText ?? '';
  return File(args[1]).readAsStringSync();
}
