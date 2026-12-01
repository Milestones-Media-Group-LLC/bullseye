import 'package:build/build.dart';

import 'generate.dart';

Builder registryBuilder(BuilderOptions options) => const RegistryBuilder();

class RegistryBuilder implements Builder {
  const RegistryBuilder();

  @override
  Map<String, List<String>> get buildExtensions => const {
        'lib/bullseye_plugins.yaml': ['lib/src/generated/registry.g.dart'],
      };

  @override
  Future<void> build(BuildStep buildStep) async {
    final yaml = await buildStep.readAsString(buildStep.inputId);
    await buildStep.writeAsString(
      AssetId(buildStep.inputId.package, 'lib/src/generated/registry.g.dart'),
      generateRegistry(yaml),
    );
  }
}
