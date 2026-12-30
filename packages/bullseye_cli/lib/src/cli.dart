import 'dart:convert';
import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';

import 'baseline.dart';
import 'generated/registry.g.dart';

const usage = '''
bullseye map [dir]       write .bullseye/graph.json, brief.md, scan.md
bullseye brief [dir]     print the brief
bullseye query <type> [dir]
bullseye findings [--files] [--fail-on=<info|warning|error>] [--baseline=<path>] [--update-baseline=<path>] [dir]
                         output versioned JSON findings and graph, or list scanned files
bullseye analyze [file]  collapse dart analyze --format=machine
bullseye test [file]     collapse dart test --reporter json

Pass - or omit the file to read stdin for analyze and test.
''';

int runCli(
  List<String> args, {
  String? stdinText,
  void Function(String line)? write,
  void Function(String line)? writeError,
}) {
  final void Function(String) out = write ?? stdout.writeln;
  final void Function(String) err = writeError ?? stderr.writeln;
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
      return _runFindings(args.sublist(1), out, err);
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

int _runFindings(
  List<String> args,
  void Function(String line) out,
  void Function(String line) err,
) {
  var filesOnly = false;
  Severity? failOn;
  String? baselinePath;
  String? updateBaselinePath;
  String? dirPath;

  String? takeValue(String flag, int index) {
    if (index + 1 >= args.length) {
      err('bullseye findings: missing value for $flag');
      return null;
    }
    return args[index + 1];
  }

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--files') {
      filesOnly = true;
    } else if (arg == '--fail-on' || arg.startsWith('--fail-on=')) {
      final raw = arg.startsWith('--fail-on=')
          ? arg.substring('--fail-on='.length)
          : takeValue('--fail-on', i++);
      if (raw == null) return 64;
      final parsed = _parseSeverity(raw);
      if (parsed == null) {
        err(
          'bullseye findings: invalid --fail-on value "$raw" (expected info, warning, or error)',
        );
        return 64;
      }
      failOn = parsed;
    } else if (arg == '--baseline' || arg.startsWith('--baseline=')) {
      final raw = arg.startsWith('--baseline=')
          ? arg.substring('--baseline='.length)
          : takeValue('--baseline', i++);
      if (raw == null || raw.isEmpty) {
        err('bullseye findings: --baseline requires a file path');
        return 64;
      }
      baselinePath = raw;
    } else if (arg == '--update-baseline' ||
        arg.startsWith('--update-baseline=')) {
      final raw = arg.startsWith('--update-baseline=')
          ? arg.substring('--update-baseline='.length)
          : takeValue('--update-baseline', i++);
      if (raw == null || raw.isEmpty) {
        err('bullseye findings: --update-baseline requires a file path');
        return 64;
      }
      updateBaselinePath = raw;
    } else if (arg.startsWith('-')) {
      err('bullseye findings: unknown option "$arg"');
      return 64;
    } else if (dirPath == null) {
      dirPath = arg;
    } else {
      err('bullseye findings: unexpected argument "$arg"');
      return 64;
    }
  }

  if (filesOnly &&
      (failOn != null || baselinePath != null || updateBaselinePath != null)) {
    err(
      'bullseye findings: --files cannot be combined with --fail-on, --baseline, or --update-baseline',
    );
    return 64;
  }

  try {
    final dir = Directory(dirPath ?? '.');
    final project = mapDirectory(dir, plugins: bullseyePlugins);
    if (filesOnly) {
      for (final file in project.parsed) {
        out(file.path);
      }
      return 0;
    }

    FindingsBaseline? baseline;
    if (updateBaselinePath != null) {
      baseline = FindingsBaseline.fromHits(project.graph.hits);
      baseline.writeFile(File(updateBaselinePath));
    }
    if (baselinePath != null) {
      baseline = FindingsBaseline.readFile(File(baselinePath));
    }

    out(jsonEncode(project.graph.toJson()));

    if (failOn != null) {
      final matching = project.graph.hits
          .where((hit) => hit.severity.index >= failOn!.index)
          .toList();
      final failing = baseline != null
          ? baseline.unbaselinedHits(matching)
          : matching;
      if (failing.isNotEmpty) {
        err(
          'bullseye findings: ${failing.length} unbaselined finding(s) '
          'at or above severity "${failOn.name}":',
        );
        for (final hit in failing) {
          err(
            '  [${hit.severity.name}] ${hit.rule} ${hit.file}:${hit.line} — ${hit.fix}',
          );
        }
        return 1;
      }
    }
    return 0;
  } on FormatException catch (e) {
    err('bullseye findings: invalid configuration or baseline: ${e.message}');
    return 2;
  } on FileSystemException catch (e) {
    final target = e.path != null ? ' (${e.path})' : '';
    err('bullseye findings: I/O error: ${e.message}$target');
    return 2;
  }
}

Severity? _parseSeverity(String raw) {
  for (final value in Severity.values) {
    if (value.name == raw) return value;
  }
  return null;
}

String _input(List<String> args, String? stdinText) {
  if (args.length < 2 || args[1] == '-') return stdinText ?? '';
  return File(args[1]).readAsStringSync();
}
