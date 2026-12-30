// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = BlocPlugin();

class BlocPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_legacy_bloc,
    _state_bloc_multi,
    _state_bloc_yield,
    _state_bloc_stale_emit,
    _state_bloc_equatable_flags,
  ];

  const BlocPlugin()
    : super(
        id: 'bloc',
        advice: 'Bloc or Cubit of the sealed union, BlocBuilder view',
      );

  @override
  Set<String> get packages => const {'bloc', 'flutter_bloc'};

  @override
  String? stackOf(String pubspec) {
    if (pubspec.contains('flutter_bloc') ||
        RegExp(r'^\s+bloc\s*:', multiLine: true).hasMatch(pubspec)) {
      return id;
    }
    return null;
  }

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name == 'Bloc' || name == 'Cubit') return id;
    return null;
  }

  @override
  void annotate(ParsedFile file, Set<String> owners) {
    if (imports(file, 'flutter_bloc') || imports(file, 'package:bloc/')) {
      owners.add('imports bloc');
    }
    if (file.code.contains('BlocBuilder') ||
        file.code.contains('BlocProvider')) {
      owners.add('bloc');
    }
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hits = scanLines(file, [
      LineRule(
        group: _state_legacy_bloc.category,
        rule: _state_legacy_bloc.id,
        pattern: r'\bmapEventToState\b',
        fix: _state_legacy_bloc.remediation,
      ),
      LineRule(
        group: _state_bloc_multi.category,
        rule: _state_bloc_multi.id,
        pattern: r'\bMultiBlocProvider\s*\(',
        fix: _state_bloc_multi.remediation,
      ),
    ]);
    final isBloc =
        file.code.contains('extends Bloc') ||
        file.code.contains('extends Cubit');
    if (isBloc && RegExp(r'\byield\b').hasMatch(file.code)) {
      hits.add(
        Hit(
          group: _state_bloc_yield.category,
          rule: _state_bloc_yield.id,
          file: file.path,
          line: 1,
          fix: _state_bloc_yield.remediation,
        ),
      );
    }
    if (isBloc &&
        file.code.contains('await ') &&
        file.code.contains('emit(') &&
        !file.code.contains('isDone') &&
        !file.code.contains('isClosed')) {
      hits.add(
        Hit(
          group: _state_bloc_stale_emit.category,
          rule: _state_bloc_stale_emit.id,
          file: file.path,
          line: 1,
          fix: _state_bloc_stale_emit.remediation,
        ),
      );
    }
    if (file.code.contains('extends Equatable') &&
        RegExp(r'\bbool\s+isLoading\b').hasMatch(file.code)) {
      hits.add(
        Hit(
          group: _state_bloc_equatable_flags.category,
          rule: _state_bloc_equatable_flags.id,
          file: file.path,
          line: 1,
          fix: _state_bloc_equatable_flags.remediation,
        ),
      );
    }
    return hits;
  }
}

final _state_legacy_bloc = RuleDefinition(
  id: 'state.legacy_bloc',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Register on<Event> and emit the next subtype. mapEventToState is the old bloc API.',
);

final _state_bloc_multi = RuleDefinition(
  id: 'state.bloc.multi',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One bloc per screen, provided above that screen. A root MultiBlocProvider that holds every screen is a god object.',
);

final _state_bloc_yield = RuleDefinition(
  id: 'state.bloc.yield',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'emit the next subtype from on<Event>. yield is the old mapEventToState body.',
);

final _state_bloc_stale_emit = RuleDefinition(
  id: 'state.bloc_stale_emit',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'After await, return when emit.isDone (Bloc) or isClosed (Cubit) before emitting.',
);

final _state_bloc_equatable_flags = RuleDefinition(
  id: 'state.bloc.equatable_flags',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'The sealed union is the state. Equatable props on a flag object recreate the boolean soup.',
);
