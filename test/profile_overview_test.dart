import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/widgets/profile_overview.dart';

void main() {
  testWidgets(
    'public mentor profile shows split hours and switches weekdays without owner actions',
    (tester) async {
      final mentor = EligibleMentor.fromJson({
        'id': 'mentor',
        'first_name': 'Sam',
        'last_name': 'Lee',
        'course': 'IT',
        'year_level': 2,
        'specialties': ['Databases'],
        'mentor_weekly_hours': [
          {'weekday': 1, 'start_minute': 540, 'end_minute': 660},
          {'weekday': 1, 'start_minute': 840, 'end_minute': 960},
        ],
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileOverview(
              person: mentor,
              reference: DateTime.utc(2026, 11, 23),
            ),
          ),
        ),
      );
      expect(find.text('Sam Lee'), findsOneWidget);
      expect(find.text('Edit profile'), findsNothing);
      expect(find.text('Add a time slot'), findsNothing);
      await tester.ensureVisible(find.text('Tue'));
      await tester.tap(find.text('Tue'));
      await tester.pump();
      expect(find.text('No hours listed.'), findsOneWidget);
      await tester.tap(find.text('Mon'));
      await tester.pump();
      expect(find.textContaining(' – '), findsNWidgets(2));
    },
  );
}
