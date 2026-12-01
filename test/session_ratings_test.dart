import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/appointment_repository.dart';
import 'package:theregistry/pages/complete_session_page.dart';
import 'package:theregistry/pages/session_history_page.dart';
import 'package:theregistry/session_history.dart';

class _Room extends Fake implements AppointmentDetail {
  @override
  String get id => 'session';
  @override
  String get topic => 'Web development';
  @override
  String get menteeName => 'Alex';
  @override
  String get menteeId => 'mentee';
  @override
  bool get isStar => true;
  @override
  String? get customTopic => 'Git branches';
  @override
  DateTime? get scheduledAt => null;
  @override
  List<RoomMentor> get mentors => [];
}

class _Repo extends Fake implements AppointmentRepository {
  @override
  Future<AppointmentDetail?> loadDetail(String id) async => _Room();
  @override
  Stream<SessionHistory?> watchHistory(String id, Stream<void> refresh) async* {
    yield SessionHistory.fromJson({
      'appointment_id': id,
      'shared_notes': 'Practised branching.',
      'feedback_submitted': false,
      'can_leave_feedback': true,
      'is_star': true,
    });
  }
}

void main() {
  for (final mentor in [true, false]) {
    testWidgets(
      '${mentor ? "Mentor" : "Mentee"} rating validates and updates at phone width',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repo = _Repo();
        await tester.pumpWidget(
          MaterialApp(
            home: mentor
                ? CompleteSessionPage(repo, _Room())
                : SessionHistoryPage(repo, 'session', 'Web development'),
          ),
        );
        await tester.pumpAndSettle();
        if (!mentor) {
          final open = find.text('Leave feedback');
          await tester.ensureVisible(open);
          await tester.tap(open);
          await tester.pumpAndSettle();
        }
        final submit = find.text(
          mentor ? 'Save and end session' : 'Submit feedback',
        );
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.text('Choose a rating to continue.'), findsOneWidget);
        for (final n in [4, 2]) {
          final star = find.byTooltip('$n of 5');
          await tester.ensureVisible(star);
          await tester.tap(star);
          await tester.pumpAndSettle();
          expect(find.text('$n of 5'), findsOneWidget);
          expect(find.byIcon(Icons.star), findsNWidgets(n));
          expect(find.text('Choose a rating to continue.'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
