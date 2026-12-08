import '../widgets/profile_type.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';

import '../appointment_detail.dart';
import '../clinic_client.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/profile_overview.dart';
import 'clinic_profile_page.dart';

class MyProfilePage extends StatefulWidget {
  const MyProfilePage(
    this.role, {
    super.key,
    required this.signOut,
    required this.onSaved,
  });
  final String role;
  final VoidCallback signOut;
  final ValueChanged<EligibleMentor> onSaved;
  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> {
  Future<EligibleMentor> load() async {
    final user = db.auth.currentUser!;
    final row = await db
        .from('users')
        .select(
          'id,first_name,last_name,bio,course,year_level,social_url,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)',
        )
        .eq('id', user.id)
        .single();
    if ([row['first_name'], row['last_name']].join().trim().isEmpty) {
      row['first_name'] = user.userMetadata?['full_name'] ?? '';
    }
    return EligibleMentor.fromJson(row);
  }

  late Future<EligibleMentor> person = load();
  Future<void> edit([int? day]) async {
    final saved = await Navigator.push<EligibleMentor>(
      context,
      MaterialPageRoute(
        builder: (_) => ClinicProfilePage(widget.role, addDay: day),
      ),
    );
    if (saved != null && mounted) {
      widget.onSaved(saved);
      setState(() => person = Future.value(saved));
    }
  }

  @override
  Widget build(BuildContext context) => ClinicBackdrop(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
      automaticallyImplyLeading: false,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: SvgPicture.asset(
            'assets/mentee_home/brand.svg',
            width: 32,
            height: 32,
          ),
        ),
      ],
      title: const Text('My profile', style: ProfileType.title),
    ),
      body: SafeArea(
        child: FutureBuilder<EligibleMentor>(
          future: person,
          builder: (context, s) {
            if (s.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(() => person = load()),
                  child: const Text('Unable to load profile · Retry'),
                ),
              );
            }
            if (!s.hasData) return const Center(child: ClinicLoader());
            return ProfileOverview(
              person: s.data!,
              reference: clinicClock(DateTime.now()),
              mentor: widget.role == 'mentor',
              email: db.auth.currentUser?.email,
              edit: () => edit(),
              signOut: widget.signOut,
            );
          },
        ),
      ),
    ),
  );
}
