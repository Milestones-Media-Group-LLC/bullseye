import 'dart:convert';
import 'dart:io';

import 'package:bullseye_cli/bullseye_cli.dart';
import 'package:test/test.dart';

void main() {
  Directory makeWorkspace(Map<String, String> files) {
    final root = Directory.systemTemp.createTempSync('bullseye-gate');
    addTearDown(() => root.deleteSync(recursive: true));
    for (final entry in files.entries) {
      final file = File('${root.path}/${entry.key}');
      file.createSync(recursive: true);
      file.writeAsStringSync(entry.value);
    }
    return root;
  }

  const emptyCatchFile = '''
void run() {
  try {
    doWork();
  } catch (e) {}
}
void doWork() {}
''';

  const cleanFile = '''
void run() {
  doWork();
}
void doWork() {}
''';

  test('findings without --fail-on preserves exit code 0 and JSON output', () {
    final root = makeWorkspace({'lib/a.dart': emptyCatchFile});
    final out = <String>[];
    final err = <String>[];
    final code = runCli(
      ['findings', root.path],
      write: out.add,
      writeError: err.add,
    );
    expect(code, 0);
    expect(err, isEmpty);
    final decoded = jsonDecode(out.single) as Map<String, Object?>;
    expect(decoded['schemaVersion'], 2);
    expect((decoded['hits'] as List).length, 1);
  });

  test(
    '--fail-on respects severity thresholds, overrides, and suppressions',
    () {
      final root = makeWorkspace({
        'lib/a.dart': emptyCatchFile,
        'bullseye.json': jsonEncode({
          'severity': {'logic.empty_catch': 'warning'},
        }),
      });

      final out = <String>[];
      final err = <String>[];
      // warning meets --fail-on=warning -> exit 1
      expect(
        runCli(
          ['findings', '--fail-on=warning', root.path],
          write: out.add,
          writeError: err.add,
        ),
        1,
      );
      expect(jsonDecode(out.single), isA<Map<String, Object?>>());
      expect(err.join('\n'), contains('logic.empty_catch'));
      expect(err.join('\n'), contains('lib/a.dart'));

      // warning is below --fail-on=error -> exit 0
      out.clear();
      err.clear();
      expect(
        runCli(
          ['findings', '--fail-on=error', root.path],
          write: out.add,
          writeError: err.add,
        ),
        0,
      );
      expect(err, isEmpty);

      // warning meets --fail-on=info -> exit 1
      out.clear();
      err.clear();
      expect(
        runCli(
          ['findings', '--fail-on', 'info', root.path],
          write: out.add,
          writeError: err.add,
        ),
        1,
      );

      // suppressing the rule via disabledRules -> exit 0
      File('${root.path}/bullseye.json').writeAsStringSync(
        jsonEncode({
          'disabledRules': ['logic.empty_catch'],
        }),
      );
      out.clear();
      err.clear();
      expect(
        runCli(
          ['findings', '--fail-on=info', root.path],
          write: out.add,
          writeError: err.add,
        ),
        0,
      );
      expect(err, isEmpty);
    },
  );

  test('--update-baseline and --baseline ratchet existing findings by rule and file', () {
    final root = makeWorkspace({'lib/a.dart': emptyCatchFile});
    final baselinePath = '${root.path}/.bullseye-baseline.json';

    // Create baseline
    final out = <String>[];
    final err = <String>[];
    expect(
      runCli(
        ['findings', '--update-baseline=$baselinePath', root.path],
        write: out.add,
        writeError: err.add,
      ),
      0,
    );
    final baselineJson = jsonDecode(
      File(baselinePath).readAsStringSync(),
    ) as Map<String, Object?>;
    expect(baselineJson['schemaVersion'], 1);
    expect(baselineJson['entries'], [
      {'file': 'lib/a.dart', 'rule': 'logic.empty_catch', 'count': 1},
    ]);

    // Matching baseline passes --fail-on=warning
    out.clear();
    err.clear();
    expect(
      runCli(
        [
          'findings',
          '--fail-on=warning',
          '--baseline=$baselinePath',
          root.path,
        ],
        write: out.add,
        writeError: err.add,
      ),
      0,
    );
    expect(err, isEmpty);

    // Adding a second hit in the same file fails (count increase)
    File('${root.path}/lib/a.dart').writeAsStringSync('''
void run() {
  try { doWork(); } catch (e) {}
  try { doWork(); } catch (e) {}
}
void doWork() {}
''');
    out.clear();
    err.clear();
    expect(
      runCli(
        [
          'findings',
          '--fail-on=warning',
          '--baseline=$baselinePath',
          root.path,
        ],
        write: out.add,
        writeError: err.add,
      ),
      1,
    );
    expect(err.join('\n'), contains('1 unbaselined finding(s)'));
    expect(err.join('\n'), contains('lib/a.dart'));

    // Adding a hit in a new file also fails
    File('${root.path}/lib/a.dart').writeAsStringSync(emptyCatchFile);
    File('${root.path}/lib/b.dart').writeAsStringSync(emptyCatchFile);
    out.clear();
    err.clear();
    expect(
      runCli(
        [
          'findings',
          '--fail-on=warning',
          '--baseline=$baselinePath',
          root.path,
        ],
        write: out.add,
        writeError: err.add,
      ),
      1,
    );
    expect(err.join('\n'), contains('lib/b.dart'));

    // Removing findings passes against baseline
    File('${root.path}/lib/b.dart').deleteSync();
    File('${root.path}/lib/a.dart').writeAsStringSync(cleanFile);
    out.clear();
    err.clear();
    expect(
      runCli(
        [
          'findings',
          '--fail-on=warning',
          '--baseline=$baselinePath',
          root.path,
        ],
        write: out.add,
        writeError: err.add,
      ),
      0,
    );
  });

  test(
    'exit codes distinguish usage (64) from invalid config/baseline/IO (2)',
    () {
      final root = makeWorkspace({'lib/a.dart': cleanFile});
      final out = <String>[];
      final err = <String>[];

      // Invalid severity -> 64
      expect(
        runCli(
          ['findings', '--fail-on=critical', root.path],
          write: out.add,
          writeError: err.add,
        ),
        64,
      );

      // Unknown flag -> 64
      err.clear();
      expect(
        runCli(
          ['findings', '--nope', root.path],
          write: out.add,
          writeError: err.add,
        ),
        64,
      );

      // --files combined with --fail-on -> 64
      err.clear();
      expect(
        runCli(
          ['findings', '--files', '--fail-on=warning', root.path],
          write: out.add,
          writeError: err.add,
        ),
        64,
      );

      // Missing baseline file -> 2
      err.clear();
      expect(
        runCli(
          [
            'findings',
            '--fail-on=warning',
            '--baseline=${root.path}/missing.json',
            root.path,
          ],
          write: out.add,
          writeError: err.add,
        ),
        2,
      );

      // Malformed baseline JSON -> 2
      final badBaseline = File('${root.path}/bad-baseline.json')
        ..writeAsStringSync('{"schemaVersion": 99, "entries": []}');
      err.clear();
      expect(
        runCli(
          [
            'findings',
            '--fail-on=warning',
            '--baseline=${badBaseline.path}',
            root.path,
          ],
          write: out.add,
          writeError: err.add,
        ),
        2,
      );

      // Invalid bullseye.json policy -> 2
      File('${root.path}/bullseye.json')
          .writeAsStringSync('{"unknownKey": true}');
      err.clear();
      expect(
        runCli(
          ['findings', '--fail-on=warning', root.path],
          write: out.add,
          writeError: err.add,
        ),
        2,
      );
    },
  );

  test(
    'CLI entrypoint returns real process exit codes for gate and errors',
    () async {
      final root = makeWorkspace({'lib/a.dart': emptyCatchFile});
      final pkgDir =
          File('${Directory.current.path}/bin/bullseye.dart').existsSync()
          ? Directory.current.path
          : '${Directory.current.path}/packages/bullseye_cli';
      final builtBin = File(
        '${Directory(pkgDir).parent.parent.path}/build/bullseye',
      );
      final useBuilt = builtBin.existsSync();

      Future<ProcessResult> invoke(List<String> cliArgs) => useBuilt
          ? Process.run(builtBin.path, cliArgs)
          : Process.run(Platform.resolvedExecutable, [
              'run',
              'bin/bullseye.dart',
              ...cliArgs,
            ], workingDirectory: pkgDir);

      final failResult = await invoke([
        'findings',
        '--fail-on=warning',
        root.path,
      ]);
      expect(failResult.exitCode, 1);
      expect(failResult.stderr.toString(), contains('logic.empty_catch'));

      final usageResult = await invoke([
        'findings',
        '--fail-on=bogus',
        root.path,
      ]);
      expect(usageResult.exitCode, 64);

      final ioResult = await invoke([
        'findings',
        '--fail-on=warning',
        '--baseline=${root.path}/does-not-exist.json',
        root.path,
      ]);
      expect(ioResult.exitCode, 2);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
