class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.expiresOn,
  });

  final String id;
  final String name;
  final int quantity;
  final DateTime expiresOn;

  int daysLeft(DateTime today) =>
      DateTime(expiresOn.year, expiresOn.month, expiresOn.day)
          .difference(DateTime(today.year, today.month, today.day))
          .inDays;
}
