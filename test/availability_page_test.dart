import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/pages/availability_page.dart';

void main() {
  testWidgets('split windows reject overlaps and preserve the original draft', (
    tester,
  ) async {
    final initial = <int, List<Slot>>{
      1: [(540, 660)],
    };
    await tester.pumpWidget(MaterialApp(home: AvailabilityPage(initial)));
    await tester.tap(find.text('Add time slot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AM').first);
    await tester.enterText(find.byType(TextField).first, '10');
    await tester.pumpAndSettle();
    expect(find.text('Overlaps another time slot.'), findsOneWidget);
    await tester.tap(find.text('PM').first);
    await tester.pumpAndSettle();
    expect(find.text('End must be after start.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '2');
    await tester.pumpAndSettle();
    final add = find.widgetWithText(FilledButton, 'Add time slot');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove time slot'), findsNWidgets(2));
    expect(initial[1], [(540, 660)]);
  });
  testWidgets(
    'only the expanded day is edited and hours are returned explicitly',
    (tester) async {
      final initial = <int, List<Slot>>{
        2: [(540, 660), (840, 960)],
        7: [(600, 720)],
      };
      Map<int, List<Slot>>? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Edit hours'),
                onPressed: () async {
                  result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AvailabilityPage(initial, day: 2),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            160,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Edit hours'));
      expect(find.byTooltip('Remove time slot'), findsNWidgets(2));
      await tap(find.text('Tuesday'));
      expect(find.text('Add time slot'), findsNothing);
      await tap(find.text('Sunday'));
      await tap(find.byTooltip('Remove time slot'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(result, isNull);
      await tap(find.text('Edit hours'));
      await tap(find.text('Sunday'));
      await tap(find.byTooltip('Remove time slot'));
      await tap(find.text('Confirm availability'));
      expect(result?[2], initial[2]);
      expect(result?[7], isEmpty);
      expect(initial[7], [(600, 720)]);
    },
  );
}
