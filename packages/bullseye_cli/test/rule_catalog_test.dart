import 'package:bullseye_cli/bullseye_cli.dart';
import 'package:test/test.dart';

// Historical native IDs: a compatibility fixture, not a production catalog.
const legacyFileIds = <String>[
  'logic.await_setstate_without_mounted',
  'logic.empty_catch',
  'logic.fake_delay',
  'logic.print',
  'logic.shell_modal_above_navigator',
  'state.app_god',
  'state.async_value_and_union',
  'state.bloc.equatable_flags',
  'state.bloc.multi',
  'state.bloc.yield',
  'state.bloc_stale_emit',
  'state.controller_in_build',
  'state.double_owner',
  'state.flag_soup',
  'state.future_builder',
  'state.get_put_in_build',
  'state.getx.context',
  'state.getx.obx_wide',
  'state.getx.permanent',
  'state.getx.snackbar',
  'state.legacy_bloc',
  'state.obs_field',
  'state.provider.listen',
  'state.provider.mutate',
  'state.riverpod.family_without_autodispose',
  'state.riverpod.god_notifier',
  'state.riverpod.hooks_state',
  'state.riverpod.read_in_build',
  'state.riverpod.state_provider',
  'state.riverpod.watch_in_callback',
  'ux.cupertino.mixed_buttons',
  'ux.cupertino.spinner',
  'ux.cupertino.system_color',
  'ux.emoji_icon',
  'ux.exception_string',
  'ux.fullscreen_spinner',
  'ux.glass',
  'ux.greeting',
  'ux.heavy_type',
  'ux.material.card_elevation',
  'ux.media_query_size',
  'ux.purple_seed',
  'ux.screenutil',
  'ux.shrink_wrap',
  'ux.template_font',
];

/// Rules evaluated on the syntax tree rather than by pattern.
const syntaxRuleIds = {
  'logic.await_setstate_without_mounted',
  'logic.empty_catch',
  'logic.fake_delay',
  'logic.shell_modal_above_navigator',
  'state.double_owner',
  'state.flag_soup',
  'state.provider.mutate',
  'ux.exception_string',
  'ux.shrink_wrap',
};

RuleDefinition definition(String id) => RuleDefinition(
  id: id,
  category: 'test',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Review the evidence.',
);

void main() {
  test(
    'all domain-owned definitions preserve legacy identities and scopes',
    () {
      final registry = bullseyeRuleRegistry;
      expect(registry.definitions, hasLength(46));
      expect(registry.forScope(RuleScope.file).map((r) => r.id), legacyFileIds);
      expect(registry.forScope(RuleScope.workspace).map((r) => r.id), [
        'melos.flutter_import_in_dart_package',
      ]);
      for (final rule in registry.definitions) {
        expect(registry.require(rule.id), same(rule));
        expect(
          registry.findDiagnostic(rule.id.replaceAll('.', '_')),
          same(rule),
        );
        expect(rule.defaultSeverity, Severity.warning);
        expect(
          rule.requiredCapability,
          syntaxRuleIds.contains(rule.id)
              ? EvidenceCapability.syntax
              : EvidenceCapability.pattern,
          reason: rule.id,
        );
      }
      expect(registry.findDiagnostic('bullseye'), isNull);
      expect(registry.find('unknown.rule'), isNull);
      expect(() => registry.require('unknown.rule'), throwsStateError);
    },
  );

  test('duplicate IDs and diagnostic collisions are rejected', () {
    final a = definition('a.b_c');
    expect(() => RuleRegistry([a, a]), throwsArgumentError);
    expect(() => RuleRegistry([a, definition('a_b.c')]), throwsArgumentError);
    expect(
      () => RuleRegistry.fromPlugins([languagePlugin, languagePlugin]),
      throwsArgumentError,
    );
  });

  test('registry is sorted and defensively copies its definitions', () {
    final definitions = [definition('z.last'), definition('a.first')];
    final registry = RuleRegistry(definitions);
    definitions.clear();
    expect(registry.definitions.map((r) => r.id), ['a.first', 'z.last']);
    expect(() => registry.definitions.clear(), throwsUnsupportedError);
  });

  test(
    'representative emitted findings resolve to their owning definition',
    () {
      final file = parseDart('lib/example.dart', """
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
class Example {
  bool isLoading = true;
  void build() {
    print('hello');
    TextEditingController();
    Center(child: CircularProgressIndicator());
    CupertinoActivityIndicator();
    Get.put(controller);
  }
}
""");
      final registry = bullseyeRuleRegistry;
      final plugins = [languagePlugin, ...bullseyePlugins];
      final emitted = <String>{};
      for (final plugin in plugins) {
        for (final hit in plugin.scan(file)) {
          final rule = registry.require(hit.rule);
          expect(plugin.ruleDefinitions, contains(same(rule)));
          expect(rule.scope, RuleScope.file);
          expect(hit.group, rule.category);
          expect(hit.fix, rule.remediation);
          expect(hit.severity, rule.defaultSeverity);
          emitted.add(hit.rule);
        }
      }
      expect(
        emitted,
        containsAll([
          'state.flag_soup',
          'logic.print',
          'state.controller_in_build',
          'ux.fullscreen_spinner',
          'ux.cupertino.spinner',
          'state.get_put_in_build',
        ]),
      );
    },
  );
}
