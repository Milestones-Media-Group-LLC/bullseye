import 'package:bullseye_core/bullseye_core.dart';
import 'package:bullseye_bloc/bullseye_bloc.dart';
import 'package:test/test.dart';

void main() {
  test('legacy bloc and a stale emit', () {
    final parsed = parseDart('lib/a.dart', '''
class Old extends Bloc<Object, Object> {
  Stream<Object> mapEventToState(Object event) async* { yield Object(); }
  Future<void> load() async {
    await Future.value();
    emit(Object());
  }
}
class Flags extends Equatable { bool isLoading = false; }
''');
    final rules = bullseyePlugin.scan(parsed).map((hit) => hit.rule).toSet();
    expect(
      rules,
      containsAll([
        'state.legacy_bloc',
        'state.bloc.yield',
        'state.bloc_stale_emit',
        'state.bloc.equatable_flags',
      ]),
    );
    expect(bullseyePlugin.ownerOf(parsed.types.first), 'bloc');
  });

  test('comments neither create nor hide bloc findings', () {
    final cubit = parseDart('lib/cubit.dart', '''
class Counter extends Cubit<int> {
  Future<void> load() async {
    await Future.value();
    emit(1); // TODO: return when isClosed
  }
}
''');
    final notBloc = parseDart('lib/numbers.dart', '''
/// Unlike a class that extends Bloc, this just yields numbers.
Iterable<int> numbers() sync* { yield 1; }
''');
    expect(
      bullseyePlugin.scan(cubit).map((hit) => hit.rule),
      contains('state.bloc_stale_emit'),
    );
    expect(bullseyePlugin.scan(notBloc), isEmpty);
  });
}
