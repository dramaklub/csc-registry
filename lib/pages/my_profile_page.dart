import '../widgets/profile_type.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../appointment_detail.dart';
import '../clinic_client.dart';
import '../profile_options.dart';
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
    const fullSelect =
        'id,first_name,last_name,bio,course,year_level,social_url,social_links,contact_email,contact_number,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)';
    const legacySelect =
        'id,first_name,last_name,bio,course,year_level,social_url,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)';
    Map<String, dynamic> row;
    try {
      row = Map<String, dynamic>.from(
        await db.from('users').select(fullSelect).eq('id', user.id).single(),
      );
    } on PostgrestException catch (error) {
      if (error.code != '42703') rethrow;
      row = Map<String, dynamic>.from(
        await db.from('users').select(legacySelect).eq('id', user.id).single(),
      );
    }
    if ([row['first_name'], row['last_name']].join().trim().isEmpty) {
      final (firstName, lastName) = splitGoogleName(user.userMetadata);
      row['first_name'] = firstName;
      row['last_name'] = lastName;
    }
    if ((row['photo_url'] as String? ?? '').trim().isEmpty) {
      row['photo_url'] = googlePhotoUrl(user.userMetadata);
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
