import 'package:flutter_bloc/flutter_bloc.dart';

class OldBoardBloc extends Bloc<Object, Object> {
  OldBoardBloc() : super(Object());

  Stream<Object> mapEventToState(Object event) async* {
    yield Object();
  }

  Future<void> load() async {
    await Future<void>.value();
    emit(Object());
  }
}

class AppState extends ChangeNotifier {
  bool isLoading = false;
}
