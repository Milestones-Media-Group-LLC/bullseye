import 'dart:io';

import 'package:bullseye_cli/bullseye_cli.dart';
import 'package:test/test.dart';

void main() {
  final before = _example('before');
  final after = _example('after');
  final pantry = _example('pantry');

  test('the before route board is the screen agents emit', () {
    final project = mapDirectory(before, plugins: bullseyePlugins);
    expect(project.graph.stack, contains('riverpod'));
    expect(project.graph.hits.map((hit) => hit.rule).toSet(), {
      'state.flag_soup',
      'state.double_owner',
      'state.future_builder',
      'state.controller_in_build',
      'state.async_value_and_union',
      'state.riverpod.state_provider',
      'state.riverpod.watch_in_callback',
      'state.riverpod.family_without_autodispose',
      'logic.empty_catch',
      'logic.print',
      'logic.fake_delay',
      'logic.await_setstate_without_mounted',
      'ux.purple_seed',
      'ux.template_font',
      'ux.greeting',
      'ux.emoji_icon',
      'ux.fullscreen_spinner',
      'ux.heavy_type',
      'ux.glass',
      'ux.material.card_elevation',
      'ux.screenutil',
      'ux.shrink_wrap',
      'ux.exception_string',
      'ux.media_query_size',
    });
  });

  test('the after route board has no hits', () {
    final project = mapDirectory(after, plugins: bullseyePlugins);
    expect(
      project.graph.hits,
      isEmpty,
      reason: project.graph.hits
          .map((hit) => '${hit.rule} ${hit.file}:${hit.line}')
          .join('\n'),
    );
    expect(project.graph.stack, contains('riverpod'));

    final lines = <String>[];
    expect(
      runCli(['query', 'RouteBoardReady', after.path], write: lines.add),
      0,
    );
    final query = lines.join('\n');
    expect(query, contains('RouteBoardReady'));
    expect(query, contains('RouteBoardState'));
  });

  test('the pantry app, built with Bullseye in the loop, has no hits', () {
    final project = mapDirectory(pantry, plugins: bullseyePlugins);
    expect(project.graph.stack, contains('riverpod'));
    expect(
      project.graph.hits,
      isEmpty,
      reason: project.graph.hits
          .map((hit) => '${hit.rule} ${hit.file}:${hit.line}')
          .join('\n'),
    );
  });
}

Directory _example(String name) {
  final candidates = [
    Directory('../../examples/$name'),
    Directory('examples/$name'),
  ];
  return candidates.firstWhere(
    (dir) => File('${dir.path}/pubspec.yaml').existsSync(),
    orElse: () => throw StateError(
      'Missing examples/$name. Run this test from the bullseye package or the repo root.',
    ),
  );
}
