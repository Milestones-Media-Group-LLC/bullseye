import 'dart:convert';
import 'dart:io';

import 'package:bullseye_mcp/bullseye_mcp.dart';

void main() {
  stdin.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
    final response = handleMessage(line);
    if (response != null) stdout.writeln(response);
  });
}
