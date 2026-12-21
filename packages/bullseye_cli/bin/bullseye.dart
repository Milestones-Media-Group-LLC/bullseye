import 'dart:convert';
import 'dart:io';

import 'package:bullseye_cli/bullseye_cli.dart';

void main(List<String> args) {
  exit(runCli(args, stdinText: _stdinText(args)));
}

/// `analyze` and `test` read stdin when the path is omitted or `-`.
/// A real file path must not consume stdin.
String? _stdinText(List<String> args) {
  if (args.isEmpty) return null;
  final command = args.first;
  if (command != 'analyze' && command != 'test') return null;
  if (args.length >= 2 && args[1] != '-') return null;
  return _readStdin();
}

String _readStdin() {
  final bytes = <int>[];
  while (true) {
    final byte = stdin.readByteSync();
    if (byte < 0) break;
    bytes.add(byte);
  }
  return utf8.decode(bytes);
}
