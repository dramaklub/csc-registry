import 'package:flutter/material.dart';

import '../appointment_detail.dart';
import '../clinic_client.dart';
import '../widgets/profile_overview.dart';
import '../widgets/clinic_loader.dart';

class ParticipantProfilePage extends StatefulWidget {
  const ParticipantProfilePage(this.id, {required this.mentor, super.key});
  final String id;
  final bool mentor;
  @override
  State<ParticipantProfilePage> createState() => _ParticipantProfilePageState();
}

class _ParticipantProfilePageState extends State<ParticipantProfilePage> {
  Future<EligibleMentor> load() async => EligibleMentor.fromJson(
    await db
        .from('users')
        .select(
          'id,first_name,last_name,bio,course,year_level,social_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)',
        )
        .eq('id', widget.id)
        .single(),
  );
  late Future<EligibleMentor> profile = load();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile')),
    body: SafeArea(
      child: FutureBuilder<EligibleMentor>(
        future: profile,
        builder: (context, s) {
          if (s.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => profile = load()),
                child: const Text('Unable to load profile · Retry'),
              ),
            );
          }
          if (!s.hasData) return const Center(child: ClinicLoader());
          return ProfileOverview(
            person: s.data!,
            mentor: widget.mentor,
            reference: clinicClock(DateTime.now()),
          );
        },
      ),
    ),
  );
}
