import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = BlocPlugin();

class BlocPlugin extends BullseyePlugin {
  const BlocPlugin()
      : super(
          id: 'bloc',
          advice: 'Bloc or Cubit of the sealed union, BlocBuilder view',
        );

  @override
  String? stackOf(String pubspec) {
    if (pubspec.contains('flutter_bloc') || RegExp(r'^\s+bloc\s*:', multiLine: true).hasMatch(pubspec)) return id;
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
    if (imports(file, 'flutter_bloc') || imports(file, 'package:bloc/')) owners.add('imports bloc');
    if (file.source.contains('BlocBuilder') || file.source.contains('BlocProvider')) owners.add('bloc');
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hits = scanLines(file, [
      LineRule(
        group: 'state',
        rule: 'state.legacy_bloc',
        pattern: r'\bmapEventToState\b',
        fix: 'Register on<Event> and emit the next subtype. mapEventToState is the old bloc API.',
      ),
      LineRule(
        group: 'state',
        rule: 'state.bloc.multi',
        pattern: r'\bMultiBlocProvider\s*\(',
        fix: 'One bloc per screen, provided above that screen. A root MultiBlocProvider that holds every screen is a god object.',
      ),
    ]);
    final isBloc = file.source.contains('extends Bloc') || file.source.contains('extends Cubit');
    if (isBloc && RegExp(r'\byield\b').hasMatch(file.source)) {
      hits.add(Hit(
        group: 'state',
        rule: 'state.bloc.yield',
        file: file.path,
        line: 1,
        fix: 'emit the next subtype from on<Event>. yield is the old mapEventToState body.',
      ));
    }
    if (isBloc &&
        file.source.contains('await ') &&
        file.source.contains('emit(') &&
        !file.source.contains('isDone') &&
        !file.source.contains('isClosed')) {
      hits.add(Hit(
        group: 'state',
        rule: 'state.bloc_stale_emit',
        file: file.path,
        line: 1,
        fix: 'After await, return when emit.isDone (Bloc) or isClosed (Cubit) before emitting.',
      ));
    }
    if (file.source.contains('extends Equatable') && RegExp(r'\bbool\s+isLoading\b').hasMatch(file.source)) {
      hits.add(Hit(
        group: 'state',
        rule: 'state.bloc.equatable_flags',
        file: file.path,
        line: 1,
        fix: 'The sealed union is the state. Equatable props on a flag object recreate the boolean soup.',
      ));
    }
    return hits;
  }
}
