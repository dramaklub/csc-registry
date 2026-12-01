import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:theregistry/widgets/session_clock.dart';

void main() {
  testWidgets(
    'Both roles see elapsed time and only the mentor can initiate wrap-up',
    (tester) async {
      final start = DateTime.now().subtract(const Duration(minutes: 12));
      var endings = 0;
      Widget room(bool mentor) => MaterialApp(
        home: Scaffold(
          body: SessionClock(
            start: start,
            topic: 'Web development',
            notesStarted: true,
            onEnd: mentor ? () => endings++ : null,
          ),
        ),
      );
      await tester.pumpWidget(room(false));
      expect(find.textContaining('00:12:'), findsOneWidget);
      expect(
        find.text('Your mentor has started the session notes.'),
        findsOneWidget,
      );
      expect(find.text('Swipe up to end'), findsNothing);
      await tester.pumpWidget(room(true));
      await tester.drag(find.text('Swipe up to end'), const Offset(0, -90));
      expect(endings, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
