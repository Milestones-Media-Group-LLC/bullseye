import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry/pantry_controller.dart';
import 'package:pantry/pantry_repository.dart';
import 'package:pantry/pantry_item.dart';
import 'package:pantry/pantry_screen.dart';
import 'package:pantry/pantry_state.dart';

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

  testWidgets('search narrows the list and says when nothing matches', (tester) async {
    await tester.pumpWidget(_app(PantryRepository(latency: Duration.zero, failureRate: 0)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(SearchBar), 'RICE');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Basmati rice'), findsOneWidget);

    await tester.enterText(find.byType(SearchBar), 'flour');
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches "flour".'), findsOneWidget);
  });

  testWidgets('the detail screen changes the quantity the list shows, and removes', (tester) async {
    await tester.pumpWidget(_app(PantryRepository(latency: Duration.zero, failureRate: 0)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eggs'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('One more'));
    await tester.pumpAndSettle();
    expect(find.text('11'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('× 11'), findsOneWidget);

    await tester.tap(find.text('Eggs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove Eggs'));
    await tester.pumpAndSettle();
    expect(find.text('Eggs'), findsNothing);
    expect(find.byType(ListTile), findsNWidgets(3));
  });

  test('a failed quantity save does not undo a later one', () async {
    final repo = _ScriptedRepository();
    final container = ProviderContainer(overrides: [pantryRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(container.dispose);
    container.listen(pantryProvider, (_, _) {});
    final controller = container.read(pantryProvider.notifier);
    await controller.load();
    final eggs = (container.read(pantryProvider) as PantryReady).byId('2')!;

    final first = controller.setQuantity(eggs, 11);
    final eleven = (container.read(pantryProvider) as PantryReady).byId('2')!;
    final second = controller.setQuantity(eleven, 12);
    repo.updates[1].complete();
    await second;
    repo.updates[0].completeError(const PantryUnavailable());
    await first;

    expect((container.read(pantryProvider) as PantryReady).byId('2')!.quantity, 12);
  });

  testWidgets('a failed load says what to do and retries', (tester) async {
    await tester.pumpWidget(_app(PantryRepository(latency: Duration.zero, failureRate: 1)));
    await tester.pumpAndSettle();

    expect(find.text('Pantry unavailable'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
  });
}

/// Holds each quantity save open until the test completes it.
class _ScriptedRepository extends PantryRepository {
  _ScriptedRepository() : super(latency: Duration.zero, failureRate: 0);

  final updates = <Completer<void>>[];

  @override
  Future<void> update(PantryItem item) {
    final completer = Completer<void>();
    updates.add(completer);
    return completer.future;
  }
}
