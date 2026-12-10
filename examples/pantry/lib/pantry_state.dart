import 'pantry_item.dart';

enum PantryFilter { all, expiringSoon, expired }

/// Every screen a person can see. Nothing else compiles.
sealed class PantryState {
  const PantryState();
}

final class PantryLoading extends PantryState {
  const PantryLoading();
}

final class PantryFailed extends PantryState {
  const PantryFailed(this.message);

  final String message;
}

final class PantryEmpty extends PantryState {
  const PantryEmpty();
}

final class PantryReady extends PantryState {
  const PantryReady({required this.items, this.filter = PantryFilter.all, this.notice});

  final List<PantryItem> items;
  final PantryFilter filter;

  /// A one-line result of the last change that failed, such as a removal.
  final String? notice;

  List<PantryItem> visible(DateTime today) {
    final sorted = [...items]..sort((a, b) => a.expiresOn.compareTo(b.expiresOn));
    return switch (filter) {
      PantryFilter.all => sorted,
      PantryFilter.expiringSoon => sorted.where((item) {
          final days = item.daysLeft(today);
          return days >= 0 && days <= 3;
        }).toList(),
      PantryFilter.expired => sorted.where((item) => item.daysLeft(today) < 0).toList(),
    };
  }
}
