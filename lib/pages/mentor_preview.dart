import 'package:flutter/material.dart';

import '../appointment_detail.dart';
import '../widgets/profile_overview.dart';

class MentorPreview extends StatelessWidget {
  const MentorPreview(this.mentor, this.reference, {super.key});
  final EligibleMentor mentor;
  final DateTime reference;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: .88,
      child: Column(
        children: [
          Expanded(
            child: ProfileOverview(person: mentor, reference: reference),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Choose this mentor'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
