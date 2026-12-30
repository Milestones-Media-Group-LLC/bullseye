import 'dart:convert';
import 'dart:io';

import 'package:bullseye_mcp/bullseye_mcp.dart';

void main(List<String> args) {
  final roots = <Directory>[];
  for (var i = 0; i < args.length; i++) {
    if (args[i] != '--root' || i + 1 >= args.length) {
      stderr.writeln('Usage: bullseye-mcp [--root <authorized-directory>]...');
      exit(64);
    }
    roots.add(Directory(args[++i]));
  }
  final access = WorkspaceAccess(roots.isEmpty ? [Directory.current] : roots);
  serve(
    stdin.transform(utf8.decoder).transform(const LineSplitter()),
    stdout,
    access: access,
  );
}
