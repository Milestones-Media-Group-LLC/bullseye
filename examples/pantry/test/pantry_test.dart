import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry/pantry_controller.dart';
import 'package:pantry/pantry_repository.dart';
import 'package:pantry/pantry_screen.dart';

Widget _app(PantryRepository repo) => ProviderScope(
      overrides: [pantryRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: PantryScreen()),
    );

void main() {
  testWidgets('loads, then lists items soonest expiry first', (tester) async {
    await tester.pumpWidget(_app(PantryRepository(latency: Duration.zero, failureRate: 0)));
    expect(find.bySemanticsLabel('Loading pantry'), findsOneWidget);
    await tester.pumpAndSettle();

    final names = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title! as Text).data)
        .toList();
    expect(names, ['Spinach', 'Oat milk', 'Eggs', 'Basmati rice']);
    expect(find.text('Expired 1 day ago'), findsOneWidget);
  });

  testWidgets('the expired filter keeps only what has expired', (tester) async {
    await tester.pumpWidget(_app(PantryRepository(latency: Duration.zero, failureRate: 0)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Expired'));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Spinach'), findsOneWidget);
  });

  testWidgets('a failed load says what to do and retries', (tester) async {
    await tester.pumpWidget(_app(PantryRepository(latency: Duration.zero, failureRate: 1)));
    await tester.pumpAndSettle();

    expect(find.text('Pantry unavailable'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
  });
}
