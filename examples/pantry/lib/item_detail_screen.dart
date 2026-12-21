import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'pantry_controller.dart';
import 'pantry_item.dart';
import 'pantry_state.dart';

/// One item, read from the same owner as the list. Removing it pops back.
class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({required this.itemId, super.key});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pantryProvider);
    final controller = ref.read(pantryProvider.notifier);
    final item = state is PantryReady ? state.byId(itemId) : null;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This item is no longer in the pantry.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(item.name)),
      body: _ItemDetail(
        item: item,
        today: DateTime.now(),
        notice: state is PantryReady ? state.notice : null,
        onQuantity: (quantity) => controller.setQuantity(item, quantity),
        onRemove: () {
          controller.remove(item);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _ItemDetail extends StatelessWidget {
  const _ItemDetail({
    required this.item,
    required this.today,
    required this.notice,
    required this.onQuantity,
    required this.onRemove,
  });

  final PantryItem item;
  final DateTime today;
  final String? notice;
  final ValueChanged<int> onQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = item.daysLeft(today);
    final expires = MaterialLocalizations.of(context).formatFullDate(item.expiresOn);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(days < 0 ? 'Expired on $expires' : 'Expires on $expires', style: theme.textTheme.bodyLarge),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text('Quantity', style: theme.textTheme.titleMedium)),
            IconButton.outlined(
              tooltip: 'One fewer',
              onPressed: item.quantity > 1 ? () => onQuantity(item.quantity - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 48,
              child: Text(
                '${item.quantity}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
            IconButton.outlined(
              tooltip: 'One more',
              onPressed: () => onQuantity(item.quantity + 1),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (notice case final notice?) ...[
          const SizedBox(height: 16),
          Text(notice, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 32),
        OutlinedButton(onPressed: onRemove, child: Text('Remove ${item.name}')),
      ],
    );
  }
}
