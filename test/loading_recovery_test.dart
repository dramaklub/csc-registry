import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/appointment_feed.dart';
import 'package:theregistry/appointment_repository.dart';
import 'package:theregistry/pages/mentee_home.dart';
import 'package:theregistry/pages/mentor_lobby.dart';
import 'package:theregistry/pages/mentor_request_page.dart';
import 'package:theregistry/pages/session_room_page.dart';
import 'package:theregistry/widgets/clinic_backdrop.dart';
import 'package:theregistry/widgets/clinic_connection.dart';
import 'package:theregistry/widgets/clinic_feedback.dart';
import 'package:theregistry/widgets/clinic_loader.dart';
import 'package:theregistry/widgets/request_sheet.dart';

class _FakeAuth extends Fake implements GoTrueClient {
  @override
  User get currentUser => const User(
    id: 'mentee-1',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '',
  );
}

class _FakeClient extends Fake implements SupabaseClient {
  @override
  final auth = _FakeAuth();
}

class _DetailRepo extends Fake implements AppointmentRepository {
  @override
  final client = _FakeClient();
  final events = StreamController<AppointmentDetail?>.broadcast();
  int refreshCount = 0;

  @override
  Stream<AppointmentDetail?> watchDetail(String id, {Stream<void>? refresh}) {
    refresh?.listen((_) => refreshCount++);
    return events.stream;
  }

  @override
  Future<DateTime?> loadRequestedAt(String id) async => null;

  @override
  Future<String?> loadPhotoUrl(String id) async => null;
}

class _LobbyRepo extends Fake implements AppointmentRepository {
  _LobbyRepo(this.streams);
  final List<Stream<AppointmentFeed>> streams;
  int calls = 0;

  @override
  Stream<AppointmentFeed> watchFeed({
    Duration interval = const Duration(seconds: 5),
  }) => streams[calls++];
}

AppointmentSummary _sampleSummary() => AppointmentSummary.fromJson({
  'id': 'req-1',
  'topic': 'Databases',
  'mentee_name': 'Alex',
  'created_at': '2026-12-08T08:00:00Z',
  'section': 'open',
  'status': 'pending',
  'mentor_ready': false,
  'mentee_ready': false,
});

AppointmentDetail _sampleDetail(String status, {bool canClaim = true}) =>
    AppointmentDetail.fromJson({
      'id': 'req-1',
      'topic': 'Databases',
      'status': status,
      'mentee_id': 'mentee-1',
      'mentee_name': 'Alex',
      'mentee_ready': false,
      'mentor_ready': false,
      'can_claim': canClaim,
      'can_join': false,
      'can_ready': false,
      'can_finalize': false,
      'notes_started': false,
      'mentors': const <Map<String, dynamic>>[],
    });

void main() {
  testWidgets('mentor request sheet shows skeleton, retries error, and distinguishes outcomes', (
    tester,
  ) async {
    final repo = _DetailRepo();
    addTearDown(repo.events.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MentorRequestPage(repo, _sampleSummary())),
      ),
    );

    expect(find.byType(RequestSheetSkeleton), findsOneWidget);
    expect(find.text('Back to lobby'), findsOneWidget);

    repo.events.addError(Exception('offline'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Couldn’t load this request'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(repo.refreshCount, 1);

    repo.events.add(_sampleDetail('accepted', canClaim: false));
    await tester.pump();
    expect(find.text('Request already claimed'), findsOneWidget);

    repo.events.add(_sampleDetail('cancelled', canClaim: false));
    await tester.pump();
    expect(find.text('Request cancelled'), findsOneWidget);

    repo.events.add(null);
    await tester.pump();
    expect(find.text('Request unavailable'), findsOneWidget);
  });

  testWidgets('mentee request sheet shows skeleton, retry state, and cancelled outcome', (
    tester,
  ) async {
    final repo = _DetailRepo();
    addTearDown(repo.events.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showMenteeRequest(context, repo, 'req-1'),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestSheetSkeleton), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);

    repo.events.addError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load this request'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(repo.refreshCount, 1);

    repo.events.add(_sampleDetail('cancelled', canClaim: false));
    await tester.pumpAndSettle();
    expect(find.text('Request cancelled'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);
  });

  testWidgets('mentor lobby hides empty copy until loaded and recovers from error', (
    tester,
  ) async {
    final first = StreamController<AppointmentFeed>();
    final second = StreamController<AppointmentFeed>();
    addTearDown(() async {
      await first.close();
      await second.close();
    });
    final repo = _LobbyRepo([first.stream, second.stream]);

    await tester.pumpWidget(
      MaterialApp(
        home: MentorLobby(name: 'Jamie', repository: repo, openProfile: () {}),
      ),
    );

    expect(find.text('Eligible\nRequests'), findsOneWidget);
    expect(find.byType(FeedSkeleton), findsOneWidget);
    expect(find.text('No eligible requests yet.'), findsNothing);
    expect(find.text('No active rooms.'), findsNothing);

    first.addError(Exception('offline'));
    await tester.pump();
    expect(find.text('Couldn’t load the lobby'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.byType(FeedSkeleton), findsOneWidget);

    second.add(AppointmentFeed.fromJson([]));
    await tester.pumpAndSettle();
    expect(find.text('00'), findsOneWidget);
    expect(find.text('No eligible requests yet.'), findsOneWidget);
    expect(find.text('No active rooms.'), findsOneWidget);
  });

  testWidgets('cold launch uses branded transition and respects reduced motion', (
    tester,
  ) async {
    final probe = Completer<bool>();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: ClinicConnection(
            probe: () => probe.future,
            child: const Text('Ready'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ClinicTransition), findsOneWidget);
    expect(find.byType(ClinicBackdrop), findsOneWidget);
    expect(find.byType(ClinicLoader), findsOneWidget);
    expect(find.text('Opening The Registry'), findsOneWidget);
    expect(find.text('Checking your clinic connection…'), findsOneWidget);

    probe.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'switching to profile and back keeps single-subscription feed alive',
    (tester) async {
      final menteeFeed = StreamController<AppointmentFeed>();
      final mentorFeed = StreamController<AppointmentFeed>();
      addTearDown(() async {
        await menteeFeed.close();
        await mentorFeed.close();
      });
      menteeFeed.add(AppointmentFeed.fromJson([]));
      mentorFeed.add(AppointmentFeed.fromJson([]));

      await tester.pumpWidget(
        MaterialApp(
          home: MenteeHome(
            name: 'Sam',
            watchFeed: () => menteeFeed.stream,
            newRequest: (_) async => false,
            profileTab: const Center(child: Text('Mentee Profile')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Mentee Profile'), findsOneWidget);
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      expect(find.text('No pending requests yet.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final repo = _LobbyRepo([mentorFeed.stream]);
      await tester.pumpWidget(
        MaterialApp(
          home: MentorLobby(
            name: 'Jamie',
            repository: repo,
            profileTab: const Center(child: Text('Mentor Profile')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Mentor Profile'), findsOneWidget);
      await tester.tap(find.byTooltip('Lobby'));
      await tester.pumpAndSettle();
      expect(find.text('No eligible requests yet.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cancelled history session matches completed Session Log layout', (
    tester,
  ) async {
    final repo = _DetailRepo();
    addTearDown(repo.events.close);

    await tester.pumpWidget(
      MaterialApp(home: SessionRoomPage(repo, 'req-1')),
    );
    repo.events.add(_sampleDetail('cancelled', canClaim: false));
    await tester.pumpAndSettle();

    expect(find.text('Session Log'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Participants · 1'), findsOneWidget);
    expect(find.text('Request details'), findsOneWidget);
    expect(find.text('Topic'), findsOneWidget);
    expect(find.text('Databases'), findsOneWidget);
    expect(find.text('Requested at'), findsOneWidget);
    expect(find.text('Back to History'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
