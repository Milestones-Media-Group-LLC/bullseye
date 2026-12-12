import 'dart:math';

import 'pantry_item.dart';

class PantryUnavailable implements Exception {
  const PantryUnavailable();
}

/// In-memory stand-in for a backend. The latency and the occasional failure
/// are deliberate, so the loading and failed screens are reachable.
class PantryRepository {
  PantryRepository({
    this.latency = const Duration(milliseconds: 400),
    this.failureRate = 0.1,
    Random? random,
  }) : _random = random ?? Random();

  final Duration latency;

  /// Share of round trips that fail, from 0 to 1.
  final double failureRate;
  final Random _random;
  final _items = <PantryItem>[
    PantryItem(id: '1', name: 'Oat milk', quantity: 2, expiresOn: _inDays(3)),
    PantryItem(id: '2', name: 'Eggs', quantity: 10, expiresOn: _inDays(12)),
    PantryItem(id: '3', name: 'Spinach', quantity: 1, expiresOn: _inDays(-1)),
    PantryItem(id: '4', name: 'Basmati rice', quantity: 1, expiresOn: _inDays(240)),
  ];

  static DateTime _inDays(int days) => DateTime.now().add(Duration(days: days));

  Future<void> _roundTrip() async {
    // ignore: bullseye_plugin/logic_fake_delay
    await Future<void>.delayed(latency);
    if (_random.nextDouble() < failureRate) throw const PantryUnavailable();
  }

  Future<List<PantryItem>> fetchAll() async {
    await _roundTrip();
    return List.unmodifiable(_items);
  }

  Future<PantryItem> add(String name, int quantity, DateTime expiresOn) async {
    await _roundTrip();
    final item = PantryItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      quantity: quantity,
      expiresOn: expiresOn,
    );
    _items.add(item);
    return item;
  }

  Future<void> update(PantryItem item) async {
    await _roundTrip();
    final index = _items.indexWhere((existing) => existing.id == item.id);
    if (index >= 0) _items[index] = item;
  }

  Future<void> remove(String id) async {
    await _roundTrip();
    _items.removeWhere((item) => item.id == id);
  }
}
