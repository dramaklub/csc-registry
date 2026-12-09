import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../widgets/clinic_backdrop.dart';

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
  Future<EligibleMentor> load() async {
    const fullSelect =
        'id,first_name,last_name,bio,course,year_level,social_url,social_links,contact_email,contact_number,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)';
    const legacySelect =
        'id,first_name,last_name,bio,course,year_level,social_url,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)';
    try {
      return EligibleMentor.fromJson(
        await db.from('users').select(fullSelect).eq('id', widget.id).single(),
      );
    } on PostgrestException catch (error) {
      if (error.code != '42703') rethrow;
      return EligibleMentor.fromJson(
        await db
            .from('users')
            .select(legacySelect)
            .eq('id', widget.id)
            .single(),
      );
    }
  }
  late Future<EligibleMentor> profile = load();
  @override
  Widget build(BuildContext context) => ClinicBackdrop(
    footerDots: false,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: const Text('Participant profile'),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.tonal(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to session'),
          ),
        ),
      ),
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
    ),
  );
}
