import 'package:bullseye_core/bullseye_core.dart';

import 'generated/registry.g.dart';

/// Assembly only. Domain implementations own every rule definition.
final bullseyeRuleRegistry = RuleRegistry.fromPlugins([
  languagePlugin,
  ...bullseyePlugins,
]);
