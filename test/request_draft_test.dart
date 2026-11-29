import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theregistry/appointment_repository.dart';
import 'package:theregistry/pages/request_topic_page.dart';

class _Topics extends Fake implements AppointmentRepository {
  @override
  Future<List<String>> loadTopics() async => ['Other'];
}

void main() {
  testWidgets('returning home preserves the unsent topic form', (tester) async {
    final draft = RequestDraft()..topic = 'Other';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RequestTopicPage(_Topics(), draft),
              ),
            ),
            child: const Text('New request'),
          ),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('New request'));
      await tester.pumpAndSettle();
    }

    await open();
    final field = find.byKey(const ValueKey('course'));
    await tester.enterText(field, 'CS101');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await open();
    expect(tester.widget<TextFormField>(field).initialValue, 'CS101');
    expect(draft.topic, 'Other');
  });
}
