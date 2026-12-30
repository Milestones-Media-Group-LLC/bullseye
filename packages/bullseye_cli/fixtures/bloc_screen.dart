import 'package:flutter_bloc/flutter_bloc.dart';

sealed class RouteBoardEvent {
  const RouteBoardEvent();
}

final class RouteBoardOpened extends RouteBoardEvent {
  const RouteBoardOpened();
}

class RouteBoardBloc extends Bloc<RouteBoardEvent, RouteBoardState> {
  RouteBoardBloc() : super(const RouteBoardLoading()) {
    on<RouteBoardOpened>(_open);
  }

  Future<void> _open(
    RouteBoardOpened event,
    Emitter<RouteBoardState> emit,
  ) async {
    final routes = await Future<List<String>>.value(const []);
    if (emit.isDone) return;
    emit(routes.isEmpty ? const RouteBoardLoading() : RouteBoardReady(routes));
  }
}

class RouteBoardReady {
  RouteBoardReady(this.routes);
  final List<String> routes;
}

class RouteBoardLoading {
  const RouteBoardLoading();
}
