import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_material/bullseye_material.dart';
import 'package:test/test.dart';

void main() {
  test('purple seed is material, and only when material is imported', () {
    const body = 'Widget build() => Container(color: Colors.deepPurple);';
    final withKit = parseDart('lib/a.dart', "import 'package:flutter/material.dart';\n$body");
    final without = parseDart('lib/b.dart', body);
    expect(bullseyePlugin.scan(withKit).map((hit) => hit.rule), contains('ux.purple_seed'));
    expect(bullseyePlugin.scan(without), isEmpty);
  });
}
