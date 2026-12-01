import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_cupertino/bullseye_cupertino.dart';
import 'package:test/test.dart';

void main() {
  test('mixing button kits is a cupertino miss', () {
    final parsed = parseDart('lib/a.dart', '''
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
class Page extends StatelessWidget {
  Widget build(BuildContext context) => Column(children: [
    CupertinoButton(child: Text('a'), onPressed: () {}),
    ElevatedButton(onPressed: () {}, child: Text('b')),
  ]);
}
''');
    expect(bullseyePlugin.scan(parsed).map((hit) => hit.rule), contains('ux.cupertino.mixed_buttons'));
  });
}
