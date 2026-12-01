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
    expect(rules, containsAll(['state.legacy_bloc', 'state.bloc.yield', 'state.bloc_stale_emit', 'state.bloc.equatable_flags']));
    expect(bullseyePlugin.ownerOf(parsed.types.first), 'bloc');
  });
}
