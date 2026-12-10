import 'dart:convert';
import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';

import 'generated/registry.g.dart';

const usage = '''
bullseye map [dir]       write .bullseye/graph.json, brief.md, scan.md
bullseye brief [dir]     print the brief
bullseye query <type> [dir]
bullseye findings [--files] [dir]  output versioned JSON findings and graph, or list scanned files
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
      final dir = Directory(args.length > 1 ? args[1] : '.');
      out(renderBrief(mapDirectory(dir, plugins: bullseyePlugins)).trimRight());
      return 0;
    case 'query':
      if (args.length < 2) {
        out('bullseye query <type> [dir]');
        return 64;
      }
      final dir = Directory(args.length > 2 ? args[2] : '.');
      final graph = mapDirectory(dir, plugins: bullseyePlugins).graph;
      out(queryGraph(graph, args[1]));
      return 0;
    case 'findings':
      final filesOnly = args.length > 1 && args[1] == '--files';
      final dirArgIndex = filesOnly ? 2 : 1;
      final dir = Directory(args.length > dirArgIndex ? args[dirArgIndex] : '.');
      final project = mapDirectory(dir, plugins: bullseyePlugins);
      if (filesOnly) {
        for (final file in project.parsed) {
          out(file.path);
        }
      } else {
        out(jsonEncode(project.graph.toJson()));
      }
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
