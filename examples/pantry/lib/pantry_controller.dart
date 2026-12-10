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
    if (state case PantryReady current) {
      state = PantryReady(items: current.items, filter: filter);
    }
  }

  /// Returns whether the item was saved, so the form can stay open on failure.
  Future<bool> add(String name, int quantity, DateTime expiresOn) async {
    try {
      final item = await _repo.add(name, quantity, expiresOn);
      if (!ref.mounted) return false;
      final current = state;
      state = PantryReady(
        items: [if (current is PantryReady) ...current.items, item],
        filter: current is PantryReady ? current.filter : PantryFilter.all,
      );
      return true;
    } on PantryUnavailable {
      return false;
    }
  }

  Future<void> remove(PantryItem item) async {
    final current = state;
    if (current is! PantryReady) return;
    final rest = [...current.items]..remove(item);
    state = rest.isEmpty ? const PantryEmpty() : PantryReady(items: rest, filter: current.filter);
    try {
      await _repo.remove(item.id);
    } on PantryUnavailable {
      if (!ref.mounted) return;
      state = PantryReady(
        items: current.items,
        filter: current.filter,
        notice: '${item.name} is still in the pantry. Removing it failed; try again.',
      );
    }
  }
}
