import 'package:flutter/material.dart';

/// Screen modes for one day of routes. A refresh is not a mode.
sealed class RouteBoardState {
  const RouteBoardState();
}

final class RouteBoardLoading extends RouteBoardState {
  const RouteBoardLoading();
}

final class RouteBoardEmpty extends RouteBoardState {
  const RouteBoardEmpty({required this.day});

  final DateTime day;
}

final class RouteBoardReady extends RouteBoardState {
  const RouteBoardReady({
    required this.day,
    required this.routes,
    required this.filter,
    this.refreshing = false,
  });

  final DateTime day;
  final List<RouteStop> routes;
  final RouteFilter filter;
  final bool refreshing;
}

final class RouteBoardFailed extends RouteBoardState {
  const RouteBoardFailed({required this.day, required this.message});

  final DateTime day;
  final String message;
}

enum RouteFilter { open, done }

class RouteStop {
  const RouteStop({
    required this.id,
    required this.label,
    required this.detail,
    required this.done,
  });

  final String id;
  final String label;
  final String detail;
  final bool done;
}

class RouteBoardRepo {
  const RouteBoardRepo();

  Future<List<RouteStop>> fetch(DateTime day) async {
    if (day.weekday == DateTime.sunday) return const [];
    return const [
      RouteStop(id: '04', label: 'Dock 4', detail: 'North gate', done: false),
      RouteStop(id: '11', label: 'Harbor loop', detail: 'Pier B', done: false),
      RouteStop(id: '02', label: 'Yard 2', detail: 'Cold store', done: true),
      RouteStop(id: '18', label: 'Mill road', detail: 'Two drops', done: false),
    ];
  }
}

class RouteBoardView extends StatelessWidget {
  const RouteBoardView({
    required this.day,
    required this.state,
    required this.onRetry,
    required this.onRefresh,
    required this.onFilter,
    super.key,
  });

  final DateTime day;
  final RouteBoardState state;
  final VoidCallback onRetry;
  final VoidCallback onRefresh;
  final ValueChanged<RouteFilter> onFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = state;
    final refreshing = current is RouteBoardReady && current.refreshing;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Routes'),
        actions: [
          if (state is RouteBoardReady)
            IconButton(
              tooltip: 'Refresh routes',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(_dayLabel(day), style: theme.textTheme.titleMedium),
          ),
          if (refreshing) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: switch (state) {
              RouteBoardLoading() => const _Message(text: 'Loading routes'),
              RouteBoardEmpty() => _Message(
                text: 'No routes this day',
                action: 'Try again',
                onPressed: onRetry,
              ),
              RouteBoardFailed(:final message) => _Message(
                text: message,
                action: 'Try again',
                onPressed: onRetry,
              ),
              RouteBoardReady(:final routes, :final filter) => _Ready(
                routes: routes,
                filter: filter,
                onFilter: onFilter,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({
    required this.routes,
    required this.filter,
    required this.onFilter,
  });

  final List<RouteStop> routes;
  final RouteFilter filter;
  final ValueChanged<RouteFilter> onFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visible = [
      for (final route in routes)
        if (filter == RouteFilter.open ? !route.done : route.done) route,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              for (final value in RouteFilter.values)
                TextButton(
                  onPressed: () => onFilter(value),
                  child: Text(
                    value == RouteFilter.open ? 'Open' : 'Done',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: value == filter
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: value == filter
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? const _Message(text: 'Nothing in this filter')
              : ListView.separated(
                  itemCount: visible.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: scheme.outlineVariant),
                  itemBuilder: (context, index) {
                    final route = visible[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      leading: Text(
                        route.id,
                        style: theme.textTheme.titleMedium,
                      ),
                      title: Text(route.label),
                      subtitle: Text(route.detail),
                      trailing: Text(
                        route.done ? 'Done' : 'Open',
                        style: theme.textTheme.labelMedium,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.onPressed});

  final String text;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          if (action != null) ...[
            const SizedBox(height: 16),
            TextButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}

String _dayLabel(DateTime day) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${day.day} ${months[day.month - 1]}';
}
