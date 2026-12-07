import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_feed.dart';
import 'package:theregistry/appointment_repository.dart';
import 'package:theregistry/pages/mentor_lobby.dart';

class _Repository extends Fake implements AppointmentRepository {
  @override
  Stream<AppointmentFeed> watchFeed({
    Duration interval = const Duration(seconds: 5),
  }) async* {
    yield AppointmentFeed.fromJson([]);
  }
}

void main() {
  testWidgets('mentor can return from profile to history and lobby', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MentorLobby(
          name: '',
          repository: _Repository(),
          openProfile: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final destination in ['History', 'Lobby']) {
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(destination));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          destination == 'History' ? 'No past sessions.' : 'No active rooms.',
        ),
        findsOneWidget,
      );
    }
  });
}
