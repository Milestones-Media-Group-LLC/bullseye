import 'dart:io';

import 'model.dart';
import 'analysis_contract.dart';

/// A domain Bullseye knows about. The binary does not contain these rules.
/// A build_runner hook concatenates the plugins named in `bullseye_plugins.yaml`.
class BullseyePlugin {
  const BullseyePlugin({required this.id, required this.advice});

  /// State-stack id (`riverpod`, `getx`, `bloc`, `provider`) or a domain id.
  final String id;

  /// What to tell the agent when this is the only state stack in the pubspec.
  final String advice;

  /// Definitions owned by this domain. Legacy external plugins may omit metadata.
  List<RuleDefinition> get ruleDefinitions => const [];

  /// Non-null when [pubspec] depends on this state tool.
  String? stackOf(String pubspec) => null;

  /// Owner label for one type, or null when this plugin does not own it.
  String? ownerOf(TypeDecl type) => null;

  void annotate(ParsedFile file, Set<String> owners) {}

  List<Hit> scan(ParsedFile file) => const [];

  List<Hit> scanWorkspace(Directory root, List<ParsedFile> files) => const [];
}
