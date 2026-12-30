import 'dart:convert';
import 'dart:io';

import 'package:bullseye_mcp/bullseye_mcp.dart';

void main() {
  final initialize = handleMessage(
    jsonEncode({
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'initialize',
      'params': {'protocolVersion': '2024-11-05'},
    }),
  );
  final listTools = handleMessage(
    jsonEncode({'jsonrpc': '2.0', 'id': 2, 'method': 'tools/list'}),
  );

  stdout.writeln(initialize);
  stdout.writeln(listTools);
}
