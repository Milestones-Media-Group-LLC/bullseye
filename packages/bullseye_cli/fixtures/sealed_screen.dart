import 'package:flutter/material.dart';

sealed class RouteBoardState {
  const RouteBoardState();
}

final class RouteBoardLoading extends RouteBoardState {
  const RouteBoardLoading();
}

final class RouteBoardReady extends RouteBoardState {
  const RouteBoardReady({required this.routes, this.refreshing = false});

  final List<String> routes;
  final bool refreshing;
}

class RouteBoardView extends StatelessWidget {
  const RouteBoardView({required this.state, required this.onRetry, super.key});

  final RouteBoardState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      RouteBoardLoading() => const SizedBox.shrink(),
      RouteBoardReady(:final routes) => Text('${routes.length} open'),
    };
  }
}
