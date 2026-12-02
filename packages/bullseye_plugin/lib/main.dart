import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/findings.dart';
import 'src/rule.dart';

/// Entry the analysis server loads. Enable it from the app, not from this repo:
///
/// ```yaml
/// plugins:
///   bullseye_plugin:
///     path: /path/to/bullseye/packages/bullseye_plugin
/// ```
final plugin = BullseyeAnalyzerPlugin();

class BullseyeAnalyzerPlugin extends Plugin {
  @override
  String get name => 'bullseye';

  @override
  void register(PluginRegistry registry) {
    for (final code in bullseyeCodes) {
      registry.registerWarningRule(BullseyeRule(code));
    }
    registry.registerWarningRule(BullseyePolicyRule());
  }
}
