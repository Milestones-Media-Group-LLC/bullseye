import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = CupertinoPlugin();

class CupertinoPlugin extends BullseyePlugin {
  const CupertinoPlugin() : super(id: 'cupertino', advice: '');

  @override
  List<Hit> scan(ParsedFile file) {
    if (!imports(file, 'package:flutter/cupertino.dart')) return const [];
    final hits = scanLines(file, [
      LineRule(
        group: 'ux',
        rule: 'ux.cupertino.spinner',
        pattern: r'CupertinoActivityIndicator\s*\(',
        fix: 'If this replaces the scaffold, keep the bar and mark the region. A refresh must not clear the page.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.cupertino.system_color',
        pattern: r'CupertinoColors\.system',
        fix: 'A system color is not the product accent. Take the accent from the direction.',
      ),
    ]);
    final mixesButtons = file.source.contains('CupertinoButton') &&
        (file.source.contains('ElevatedButton') || file.source.contains('FilledButton') || file.source.contains('TextButton'));
    if (mixesButtons) {
      hits.add(Hit(
        group: 'ux',
        rule: 'ux.cupertino.mixed_buttons',
        file: file.path,
        line: 1,
        fix: 'One button family on a screen. Cupertino and Material buttons together means the kit was not chosen.',
      ));
    }
    return hits;
  }
}
