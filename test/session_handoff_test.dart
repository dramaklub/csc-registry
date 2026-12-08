import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/appointment_repository.dart';
import 'package:theregistry/pages/session_room_page.dart';

class _Auth extends Fake implements GoTrueClient {
  @override
  User get currentUser => const User(
    id: 'mentee',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '',
  );
}

class _Client extends Fake implements SupabaseClient {
  @override
  final auth = _Auth();
}

class _Repository extends Fake implements AppointmentRepository {
  @override
  final client = _Client();
  final events = StreamController<AppointmentDetail?>.broadcast();
  @override
  Stream<AppointmentDetail?> watchDetail(String id, {Stream<void>? refresh}) =>
      events.stream;
}

void main() {
  testWidgets(
    'waiting mentee enters confirmed room and sees mentor notes activity',
    (tester) async {
      final repo = _Repository();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showMenteeRequest(context, repo, 'room'),
                child: const Text('Open pending request'),
              ),
            ),
          ),
        ),
      );
      Future<void> emit(String status, {bool notes = false}) async {
        repo.events.add(
          AppointmentDetail.fromJson({
            'id': 'room',
            'topic': 'Networking',
            'status': status,
            'mentee_id': 'mentee',
            'mentee_name': 'Lloyd Ryan',
            'mentee_ready': false,
            'mentor_ready': false,
            'can_claim': false,
            'can_join': false,
            'can_ready': status == 'accepted',
            'can_finalize': false,
            'notes_started': notes,
            'started_at': DateTime.now().toUtc().toIso8601String(),
            'is_star': true,
            'mentors': [
              {'id': 'mentor', 'name': 'Jamie Reyes', 'is_primary': true},
            ],
          }),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      await tester.tap(find.text('Open pending request'));
      await tester.pump();
      await emit('pending');
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(find.text('Open pending request'));
      await tester.pump();
      await emit('pending');
      expect(find.text('Waiting for a mentor'), findsOneWidget);
      await emit('accepted');
      await tester.pump();
      await emit('accepted');
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Mark ready'), findsOneWidget);
      expect(find.text('Waiting for a mentor'), findsNothing);
      await emit('in_progress', notes: true);
      expect(find.text('Session in progress'), findsOneWidget);
      expect(
        find.text('Your mentor has started the session notes.'),
        findsOneWidget,
      );
      await emit('in_progress');
      expect(
        find.text('Your mentor has started the session notes.'),
        findsNothing,
      );
      expect(find.text('Session in progress'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      unawaited(repo.events.close());
    },
  );
}
