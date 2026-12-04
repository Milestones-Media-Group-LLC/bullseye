import 'package:bullseye_flutter/bullseye_flutter.dart';
import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

void main() {
  test('a controller constructed in build is a flutter rule', () {
    final parsed = parseDart('lib/a.dart', '''
class Page extends StatelessWidget {
  Widget build(BuildContext context) {
    final c = TextEditingController();
    return Text(c.text);
  }
}
''');
    expect(bullseyePlugin.scan(parsed).map((hit) => hit.rule), contains('state.controller_in_build'));
    expect(bullseyePlugin.ownerOf(parsed.types.single), 'stateless');
  });

  group('logic.await_setstate_without_mounted', () {
    test('triggers on Flutter State with await and setState without mounted', () {
      final parsed = parseDart('lib/page.dart', '''
class _PageState extends State<Page> {
  Future<void> load() async {
    await Future<void>.delayed(Duration.zero);
    setState(() {});
  }
}
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('logic.await_setstate_without_mounted'),
      );
    });

    test('does not trigger on pure-Dart class with await and _setState', () {
      final parsed = parseDart('lib/service.dart', '''
class Service {
  Future<void> close() async {
    await _changes.close();
    _setState(0);
  }
}
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('logic.await_setstate_without_mounted')),
      );
    });
  });

  group('ux.exception_string', () {
    test('triggers in Flutter UI file', () {
      final parsed = parseDart('lib/view.dart', '''
import 'package:flutter/material.dart';

String formatError(Object error) => error.toString();
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.exception_string'),
      );
    });

    test('does not trigger in pure-Dart file without Flutter import', () {
      final parsed = parseDart('lib/logger.dart', '''
String formatError(Object error) => error.toString();
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('ux.exception_string')),
      );
    });
  });

  group('ux.screenutil', () {
    test('triggers on .w and .sp with Flutter import', () {
      final parsed = parseDart('lib/box.dart', '''
import 'package:flutter/widgets.dart';

double width(dynamic x) => x.w + x.sp;
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.screenutil'),
      );
    });

    test('triggers on .w and .sp with flutter_screenutil import', () {
      final parsed = parseDart('lib/scale.dart', '''
import 'package:flutter_screenutil/flutter_screenutil.dart';

double width(dynamic x) => x.w;
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.screenutil'),
      );
    });

    test('triggers on ScreenUtilInit even without Flutter or screenutil import', () {
      final parsed = parseDart('lib/init.dart', '''
final widget = ScreenUtilInit();
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        contains('ux.screenutil'),
      );
    });

    test('does not trigger on .w or .sp in pure-Dart file without Flutter or screenutil import', () {
      final parsed = parseDart('lib/vector.dart', '''
double dot(dynamic a, dynamic b) => a.w + b.sp;
''');
      expect(
        bullseyePlugin.scan(parsed).map((hit) => hit.rule),
        isNot(contains('ux.screenutil')),
      );
    });
  });
}
