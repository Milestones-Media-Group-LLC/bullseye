import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'route_board.dart';

final routeBoardProvider = NotifierProvider.autoDispose
    .family<RouteBoardController, RouteBoardState, DateTime>(
      RouteBoardController.new,
    );

class RouteBoardController
    extends AutoDisposeFamilyNotifier<RouteBoardState, DateTime> {
  final _repo = const RouteBoardRepo();
  var _generation = 0;

  @override
  RouteBoardState build(DateTime day) {
    ref.onDispose(() => _generation++);
    Future<void>(() => load());
    return const RouteBoardLoading();
  }

  Future<void> load() async {
    final ticket = ++_generation;
    state = const RouteBoardLoading();
    await _fetch(ticket, refreshing: false);
  }

  Future<void> refresh() async {
    final current = state;
    if (current is! RouteBoardReady) return;
    final ticket = ++_generation;
    state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: current.filter,
      refreshing: true,
    );
    await _fetch(ticket, refreshing: true, keep: current);
  }

  void setFilter(RouteFilter filter) {
    final current = state;
    if (current is! RouteBoardReady) return;
    state = RouteBoardReady(
      day: current.day,
      routes: current.routes,
      filter: filter,
      refreshing: current.refreshing,
    );
  }

  Future<void> _fetch(
    int ticket, {
    required bool refreshing,
    RouteBoardReady? keep,
  }) async {
    final day = arg;
    try {
      final routes = await _repo.fetch(day);
      if (ticket != _generation) return;
      state = routes.isEmpty
          ? RouteBoardEmpty(day: day)
          : RouteBoardReady(
              day: day,
              routes: routes,
              filter: keep?.filter ?? RouteFilter.open,
            );
    } catch (error) {
      if (ticket != _generation) return;
      state = refreshing && keep != null
          ? keep
          : RouteBoardFailed(day: day, message: 'Could not load routes');
    }
  }
}

class RouteBoardScreen extends ConsumerWidget {
  const RouteBoardScreen({this.day, super.key});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = day ?? DateTime.now();
    final targetDay = DateTime(now.year, now.month, now.day);
    final state = ref.watch(routeBoardProvider(targetDay));
    final controller = ref.read(routeBoardProvider(targetDay).notifier);
    return RouteBoardView(
      day: targetDay,
      state: state,
      onRetry: controller.load,
      onRefresh: controller.refresh,
      onFilter: controller.setFilter,
    );
  }
}
