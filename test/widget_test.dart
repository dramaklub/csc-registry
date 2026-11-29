import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/auth_screen.dart';

void main() {
  testWidgets(
    'Google is directly reachable and a failed attempt restores the button',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final response = Completer<String?>();
      await tester.pumpWidget(
        MaterialApp(home: AuthScreen(authenticate: () => response.future)),
      );
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(find.text('Logging you in…'), findsNothing);
      expect(find.byType(ModalBarrier), findsWidgets);
      expect(find.text('Continue with Google'), findsOneWidget);
      response.complete('Please try again.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        const Color(0xFFFBE5E7),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
