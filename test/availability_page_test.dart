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
    await tester.ensureVisible(find.text('Save time slot'));
    await tester.tap(find.text('Save time slot'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove time slot'), findsNWidgets(2));
    expect(initial[1], [(540, 660)]);
  });
}
