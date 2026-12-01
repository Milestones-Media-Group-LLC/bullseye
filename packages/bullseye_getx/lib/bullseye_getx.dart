import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = GetxPlugin();

class GetxPlugin extends BullseyePlugin {
  const GetxPlugin()
      : super(
          id: 'getx',
          advice: 'GetxController field plus update(), GetBuilder view',
        );

  @override
  String? stackOf(String pubspec) => RegExp(r'^\s+get\s*:', multiLine: true).hasMatch(pubspec) ? id : null;

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name.contains('Getx') || name == 'GetView' || name == 'GetWidget') return id;
    return null;
  }

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'package:get/')) owners.add('imports getx');
  }

  @override
  List<Hit> scan(ParsedFile file) {
    return scanLines(file, [
      LineRule(
        group: 'state',
        rule: 'state.obs_field',
        pattern: r'\.obs\b',
        fix: 'One sealed value, then update(). Do not observe each flag.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.get_put_in_build',
        pattern: r'\bGet\.put\s*\(',
        fix: 'Register the controller once, in the binding or GetBuilder.init, not in build.',
        inBuild: true,
      ),
      LineRule(
        group: 'state',
        rule: 'state.getx.snackbar',
        pattern: r'\bGet\.(snackbar|dialog|bottomSheet)\s*\(',
        fix: 'A mode the person must see is an arm of the union. Get.snackbar is not the design system.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.getx.context',
        pattern: r'\bGet\.context\s*!',
        fix: 'Pass the context from the widget. Get.context is null often enough to crash.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.getx.permanent',
        pattern: r'permanent\s*:\s*true',
        fix: 'Do not keep the controller permanent across logout or an account switch.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.getx.obx_wide',
        pattern: r'\bObx\s*\(',
        fix: 'Prefer GetBuilder on the union. If you use Obx, the reactive value is the whole union, around the smallest widget.',
      ),
    ]);
  }
}
