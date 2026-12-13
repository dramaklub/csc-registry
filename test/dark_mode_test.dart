import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/appointment_feed.dart';
import 'package:theregistry/auth_screen.dart';
import 'package:theregistry/pages/availability_page.dart';
import 'package:theregistry/pages/mentee_home.dart';
import 'package:theregistry/widgets/clinic_backdrop.dart';
import 'package:theregistry/widgets/clinic_feedback.dart';
import 'package:theregistry/widgets/clinic_terms.dart';
import 'package:theregistry/widgets/clinic_theme.dart';
import 'package:theregistry/widgets/profile_overview.dart';
import 'package:theregistry/widgets/session_clock.dart';

void main() {
  testWidgets(
    'ClinicThemeToggle alternates Light and Dark when tapped repeatedly anywhere on the pill',
    (tester) async {
      addTearDown(() => clinicThemeMode.value = ThemeMode.light);
      clinicThemeMode.value = ThemeMode.light;

      late ClinicColors observed;
      await tester.pumpWidget(
        ValueListenableBuilder<ThemeMode>(
          valueListenable: clinicThemeMode,
          builder: (_, mode, _) => MaterialApp(
            theme: buildClinicTheme(Brightness.light),
            darkTheme: buildClinicTheme(Brightness.dark),
            themeMode: mode,
            home: Builder(
              builder: (context) {
                observed = ClinicColors.of(context);
                return const Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClinicThemeToggle(),
                        SizedBox(height: 12),
                        ClinicBrandMark(size: 32),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(clinicThemeMode.value, ThemeMode.light);
      expect(observed.isDark, isFalse);
      expect(observed.canvas, const Color(0xFFFAF9F6));
      expect(observed.accent, const Color(0xFF5B3F91));
      expect(find.byType(SvgPicture), findsOneWidget);

      // Tapping the same icon twice alternates Dark -> Light.
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pumpAndSettle();

      expect(clinicThemeMode.value, ThemeMode.dark);
      expect(observed.isDark, isTrue);
      expect(observed.canvas, const Color(0xFF22232A));
      expect(observed.surfaceCard, const Color(0xFF30313A));
      expect(observed.accent, const Color(0xFFFFDE59));
      expect(observed.onAccent, const Color(0xFF242326));
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(SvgPicture), findsNothing);

      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pumpAndSettle();

      expect(clinicThemeMode.value, ThemeMode.light);
      expect(observed.isDark, isFalse);
    },
  );

  testWidgets(
    'ClinicTermsConsent opens modal immediately on first tap and unlocks checkbox after closing',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildClinicTheme(Brightness.dark),
          home: const AvailabilityPage({}, setup: true),
        ),
      );

      final proceedFinder = find.ancestor(
        of: find.text('Confirm and proceed to The Registry'),
        matching: find.byType(FilledButton),
      );
      expect(proceedFinder, findsOneWidget);
      expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNull);
      expect(
        find.text('Tap Terms and Conditions to read before checking.'),
        findsNothing,
      );

      // Scroll down to the Terms card and tap the checkbox/row before reading:
      // it immediately opens the Terms popup modal.
      await tester.scrollUntilVisible(
        find.byType(ClinicTermsConsent),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(find.text('TERMS AND CONDITIONS'), findsOneWidget);
      expect(find.textContaining('ACROSS ALL SESSIONS'), findsOneWidget);

      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();

      // Still unchecked until user ticks it manually.
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNull);

      // Now tapping the checkbox checks it and enables the final button.
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('core screens and login render cleanly under Direction A dark theme', (
    tester,
  ) async {
    addTearDown(() => clinicThemeMode.value = ThemeMode.light);
    clinicThemeMode.value = ThemeMode.dark;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildClinicTheme(Brightness.dark),
        home: AuthScreen(authenticate: () async => null),
      ),
    );
    await tester.pump();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(ClinicThemeToggle), findsOneWidget);

    final feed = AppointmentFeed.fromJson([
      {
        'id': 'req-1',
        'section': 'pending',
        'status': 'pending',
        'topic': 'Algorithms',
        'mentee_name': 'Alex',
        'created_at': '2026-12-13T10:00:00Z',
        'is_star': true,
        'mentor_ready': false,
        'mentee_ready': false,
      },
      {
        'id': 'room-1',
        'section': 'active',
        'status': 'in_progress',
        'topic': 'Databases',
        'mentee_name': 'Alex',
        'mentor_name': 'Jamie',
        'scheduled_at': '2026-12-13T14:00:00Z',
        'created_at': '2026-12-13T13:00:00Z',
        'is_star': false,
        'mentor_ready': true,
        'mentee_ready': true,
      },
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildClinicTheme(Brightness.dark),
        home: MenteeHome(
          name: 'Alex',
          watchFeed: () => Stream.value(feed),
          newRequest: (_) async => false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Algorithms'), findsOneWidget);
    expect(find.text('★ STAR'), findsOneWidget);
    expect(find.text('Databases'), findsOneWidget);
    expect(find.text('Active rooms'), findsOneWidget);

    final mentor = EligibleMentor.fromJson({
      'id': 'mentor-1',
      'first_name': 'Jamie',
      'last_name': 'Reyes',
      'course': 'BSCS',
      'year_level': 4,
      'bio': 'Backend & databases mentor',
      'contact_email': 'jamie@example.com',
      'social_links': ['https://github.com/jamiereyes'],
      'specialties': ['Databases'],
      'mentor_weekly_hours': [
        {'weekday': 1, 'start_minute': 540, 'end_minute': 660},
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildClinicTheme(Brightness.dark),
        home: ClinicBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: ProfileOverview(
              person: mentor,
              reference: DateTime.utc(2026, 12, 13),
              signOut: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jamie Reyes'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildClinicTheme(Brightness.dark),
        home: Scaffold(
          body: SessionClock(
            start: DateTime.now().subtract(const Duration(minutes: 5)),
            topic: 'Databases',
            notesStarted: false,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Session in progress'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildClinicTheme(Brightness.dark),
        home: const ClinicTransition(
          'Preparing your clinic…',
          subtitle: 'Just a moment',
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Preparing your clinic…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
