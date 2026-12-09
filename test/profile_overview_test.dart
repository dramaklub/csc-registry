import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/profile_options.dart';
import 'package:theregistry/widgets/profile_overview.dart';

void main() {
  testWidgets(
    'public mentor profile shows split hours grouped by weekday without owner actions',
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
      await tester.ensureVisible(find.text('Weekly availability'));
      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('9–11 AM'), findsOneWidget);
      expect(find.text('2–4 PM'), findsOneWidget);
      expect(find.text('IT · 2nd Year'), findsOneWidget);
    },
  );

  test('Google metadata splits names cleanly and reads avatar photo', () {
    expect(
      splitGoogleName({'full_name': 'Lloyd Ryan Galon'}),
      ('Lloyd Ryan', 'Galon'),
    );
    expect(
      splitGoogleName({'full_name': 'Juan Dela Cruz'}),
      ('Juan', 'Dela Cruz'),
    );
    expect(
      splitGoogleName({'given_name': 'Sam', 'family_name': 'Reyes'}),
      ('Sam', 'Reyes'),
    );
    expect(
      splitGoogleName(null, existingFirst: 'Maria Santos'),
      ('Maria', 'Santos'),
    );
    expect(
      googlePhotoUrl({'avatar_url': 'https://lh3.googleusercontent.com/a/abc'}),
      'https://lh3.googleusercontent.com/a/abc',
    );
    expect(courseOptions, ['BSIT', 'BSCS', 'BSEMC', 'BMMA', 'BLIS']);
    expect([for (var i = 1; i <= 5; i++) yearLabel(i)], [
      '1st Year',
      '2nd Year',
      '3rd Year',
      '4th Year',
      '5th Year+',
    ]);
  });

  testWidgets(
    'profile displays contact info, multiple links, and highlighted sign out',
    (tester) async {
      final mentor = EligibleMentor.fromJson({
        'id': 'mentor',
        'first_name': 'Jamie',
        'last_name': 'Reyes',
        'course': 'BSCS',
        'year_level': 4,
        'contact_email': 'jamie@example.com',
        'contact_number': '09171234567',
        'social_links': [
          'https://github.com/jamiereyes',
          'https://linkedin.com/in/jamiereyes',
        ],
        'specialties': ['Databases'],
        'mentor_weekly_hours': const <Map<String, dynamic>>[],
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileOverview(
              person: mentor,
              reference: DateTime.utc(2026, 12, 9),
              signOut: () {},
            ),
          ),
        ),
      );
      expect(find.text('BSCS · 4th Year'), findsOneWidget);
      expect(find.text('Contact & links'), findsOneWidget);
      expect(find.text('jamie@example.com'), findsOneWidget);
      expect(find.text('09171234567'), findsOneWidget);
      expect(find.text('GitHub'), findsOneWidget);
      expect(find.text('LinkedIn'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sign out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.ancestor(
          of: find.text('Sign out'),
          matching: find.byType(OutlinedButton),
        ),
        findsOneWidget,
      );
    },
  );
}
