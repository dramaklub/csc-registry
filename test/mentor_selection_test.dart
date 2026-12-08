import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/appointment_repository.dart';
import 'package:theregistry/pages/choose_mentor_page.dart';

class _Directory extends Fake implements AppointmentRepository {
  @override
  Future<List<EligibleMentor>> loadMentorDirectory() async => [
    EligibleMentor.fromJson({
      'id': 'jamie',
      'first_name': 'Jamie',
      'last_name': 'Reyes',
      'specialties': ['Networking'],
      'mentor_weekly_hours': [],
    }),
  ];
}

void main() {
  testWidgets('selected mentor and open request rows paint on Material', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChooseMentorPage(
          repository: _Directory(),
          onMentorChanged: (_) {},
          initialMentor: 'jamie',
          topic: 'Networking',
          displayTopic: 'Networking',
          scheduled: null,
          send: (_) async => 'room',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester
          .widget<ListTile>(find.widgetWithText(ListTile, 'Jamie Reyes'))
          .selected,
      isTrue,
    );
    await tester.tap(find.text('Open to any mentor'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ListTile>(find.widgetWithText(ListTile, 'Open to any mentor'))
          .selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}
