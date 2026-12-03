import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/widgets/clinic_connection.dart';

void main() {
  testWidgets('offline launch retries and a later outage preserves the form', (
    tester,
  ) async {
    var reachable = false;
    var submissions = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) =>
            ClinicConnection(probe: () async => reachable, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                const TextField(),
                TextButton(
                  onPressed: () {
                    if (allowOnlineSubmit(context)) submissions++;
                  },
                  child: const Text('Submit'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Reconnect to open The Registry.'), findsOneWidget);
    reachable = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Keep these notes');
    reachable = false;
    await tester.pump(const Duration(seconds: 12));
    await tester.pump();
    expect(find.text('You’re offline'), findsOneWidget);
    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(submissions, 0);
    reachable = true;
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('You’re offline'), findsNothing);
    expect(find.text('Keep these notes'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
