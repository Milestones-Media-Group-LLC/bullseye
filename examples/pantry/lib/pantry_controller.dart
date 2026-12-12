import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pantry_item.dart';
import 'pantry_repository.dart';
import 'pantry_state.dart';

final pantryRepositoryProvider = Provider((ref) => PantryRepository());

final pantryProvider = NotifierProvider.autoDispose<PantryController, PantryState>(
  PantryController.new,
);

class PantryController extends Notifier<PantryState> {
  PantryRepository get _repo => ref.read(pantryRepositoryProvider);

  @override
  PantryState build() {
    ref.watch(pantryRepositoryProvider);
    Future<void>(load);
    return const PantryLoading();
  }

  Future<void> load() async {
    state = const PantryLoading();
    try {
      final items = await _repo.fetchAll();
      if (!ref.mounted) return;
      state = items.isEmpty ? const PantryEmpty() : PantryReady(items: items);
    } on PantryUnavailable {
      if (!ref.mounted) return;
      state = const PantryFailed('The pantry could not be reached. Check your connection and try again.');
    }
  }

  void setFilter(PantryFilter filter) {
    if (state case final PantryReady current) state = current.copyWith(filter: filter);
  }

  void setQuery(String query) {
    if (state case final PantryReady current) state = current.copyWith(query: query);
  }

  /// Applies the new quantity at once and puts the old one back if saving fails.
  Future<void> setQuantity(PantryItem item, int quantity) async {
    final current = state;
    if (current is! PantryReady || quantity < 1) return;
    final updated = item.withQuantity(quantity);
    state = current.copyWith(items: [for (final i in current.items) i.id == item.id ? updated : i]);
    try {
      await _repo.update(updated);
    } on PantryUnavailable {
      if (!ref.mounted) return;
      final now = state;
      // A later change owns the item now; rolling back would undo it.
      if (now is! PantryReady || !identical(now.byId(item.id), updated)) return;
      state = now.copyWith(
        items: [for (final i in now.items) i.id == item.id ? item : i],
        notice: 'The quantity of ${item.name} was not saved; try again.',
      );
    }
  }

  /// Returns whether the item was saved, so the form can stay open on failure.
  Future<bool> add(String name, int quantity, DateTime expiresOn) async {
    try {
      final item = await _repo.add(name, quantity, expiresOn);
      if (!ref.mounted) return false;
      final current = state;
      state = current is PantryReady
          ? current.copyWith(items: [...current.items, item])
          : PantryReady(items: [item]);
      return true;
    } on PantryUnavailable {
      return false;
    }
  }

  Future<void> remove(PantryItem item) async {
    final current = state;
    if (current is! PantryReady) return;
    final rest = [...current.items]..remove(item);
    state = rest.isEmpty ? const PantryEmpty() : current.copyWith(items: rest);
    try {
      await _repo.remove(item.id);
    } on PantryUnavailable {
      if (!ref.mounted) return;
      state = current.copyWith(notice: '${item.name} is still in the pantry. Removing it failed; try again.');
    }
  }
}
