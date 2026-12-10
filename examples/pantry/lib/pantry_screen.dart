import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'add_item_sheet.dart';
import 'item_detail_screen.dart';
import 'pantry_controller.dart';
import 'pantry_item.dart';
import 'pantry_state.dart';

class PantryScreen extends ConsumerWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pantryProvider);
    final controller = ref.read(pantryProvider.notifier);
    return PantryView(
      state: state,
      today: DateTime.now(),
      onRetry: controller.load,
      onFilter: controller.setFilter,
      onSearch: controller.setQuery,
      onRemove: controller.remove,
      onOpen: (item) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(itemId: item.id)),
      ),
      onAdd: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AddItemSheet(onSave: controller.add),
      ),
    );
  }
}

class PantryView extends StatelessWidget {
  const PantryView({
    required this.state,
    required this.today,
    required this.onRetry,
    required this.onFilter,
    required this.onSearch,
    required this.onRemove,
    required this.onOpen,
    required this.onAdd,
    super.key,
  });

  final PantryState state;
  final DateTime today;
  final VoidCallback onRetry;
  final ValueChanged<PantryFilter> onFilter;
  final ValueChanged<String> onSearch;
  final ValueChanged<PantryItem> onRemove;
  final ValueChanged<PantryItem> onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pantry')),
      floatingActionButton: switch (state) {
        PantryReady() || PantryEmpty() => FloatingActionButton.extended(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add item'),
          ),
        _ => null,
      },
      body: switch (state) {
        PantryLoading() => Center(
            child: Semantics(label: 'Loading pantry', child: const CircularProgressIndicator()),
          ),
        PantryFailed(:final message) => _Message(
            title: 'Pantry unavailable',
            body: message,
            action: FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ),
        PantryEmpty() => const _Message(
            title: 'Nothing stocked',
            body: 'Add what is in your cupboard and the items that expire first rise to the top.',
          ),
        PantryReady() && final ready => _ReadyList(
            ready: ready,
            today: today,
            onFilter: onFilter,
            onSearch: onSearch,
            onRemove: onRemove,
            onOpen: onOpen,
          ),
      },
    );
  }
}

class _ReadyList extends StatelessWidget {
  const _ReadyList({
    required this.ready,
    required this.today,
    required this.onFilter,
    required this.onSearch,
    required this.onRemove,
    required this.onOpen,
  });

  final PantryReady ready;
  final DateTime today;
  final ValueChanged<PantryFilter> onFilter;
  final ValueChanged<String> onSearch;
  final ValueChanged<PantryItem> onRemove;
  final ValueChanged<PantryItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final items = ready.visible(today);
    final notice = ready.notice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SearchBar(
            hintText: 'Search the pantry',
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            onChanged: onSearch,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<PantryFilter>(
            segments: const [
              ButtonSegment(value: PantryFilter.all, label: Text('All')),
              ButtonSegment(value: PantryFilter.expiringSoon, label: Text('Use soon')),
              ButtonSegment(value: PantryFilter.expired, label: Text('Expired')),
            ],
            selected: {ready.filter},
            onSelectionChanged: (selection) => onFilter(selection.single),
          ),
        ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(notice, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(switch (ready.filter) {
                    _ when ready.query.trim().isNotEmpty => 'Nothing matches "${ready.query.trim()}".',
                    PantryFilter.all => 'Nothing stocked.',
                    PantryFilter.expired => 'Nothing has expired.',
                    PantryFilter.expiringSoon => 'Nothing expires in the next three days.',
                  }),
                )
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) => _ItemRow(
                    item: items[index],
                    today: today,
                    onRemove: onRemove,
                    onOpen: onOpen,
                  ),
                ),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.today, required this.onRemove, required this.onOpen});

  final PantryItem item;
  final DateTime today;
  final ValueChanged<PantryItem> onRemove;
  final ValueChanged<PantryItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = item.daysLeft(today);
    final (label, color) = switch (days) {
      < 0 => ('Expired ${-days} ${-days == 1 ? 'day' : 'days'} ago', scheme.error),
      0 => ('Use today', scheme.error),
      <= 3 => ('Use within $days ${days == 1 ? 'day' : 'days'}', scheme.tertiary),
      _ => ('Good for $days days', scheme.onSurfaceVariant),
    };
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(item),
      background: ColoredBox(
        color: scheme.errorContainer,
        child: const Align(
          alignment: Alignment.centerRight,
          child: Padding(padding: EdgeInsets.only(right: 24), child: Text('Remove')),
        ),
      ),
      child: ListTile(
        onTap: () => onOpen(item),
        title: Text(item.name),
        subtitle: Text(label, style: TextStyle(color: color)),
        trailing: Text('× ${item.quantity}', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: text.titleMedium),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center, style: text.bodyMedium),
            if (action case final action?) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }
}
