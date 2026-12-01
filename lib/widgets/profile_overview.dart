import 'package:url_launcher/url_launcher.dart';

import 'clinic_feedback.dart';
import 'profile_photo.dart';

import 'package:flutter/material.dart';

import '../appointment_detail.dart';

class ProfileOverview extends StatefulWidget {
  const ProfileOverview({
    super.key,
    required this.person,
    required this.reference,
    this.mentor = true,
    this.email,
    this.edit,
    this.addSlot,
    this.signOut,
  });
  final EligibleMentor person;
  final DateTime reference;
  final bool mentor;
  final String? email;
  final VoidCallback? edit, signOut;
  final ValueChanged<int>? addSlot;
  @override
  State<ProfileOverview> createState() => _ProfileOverviewState();
}

class _ProfileOverviewState extends State<ProfileOverview> {
  String range(MentorWindow w) {
    String time(int m, {bool period = true}) {
      final hour = (m ~/ 60 + 11) % 12 + 1;
      final minute = m % 60;
      return '$hour${minute == 0 ? '' : ':${minute.toString().padLeft(2, '0')}'}${period ? (m >= 720 ? ' PM' : ' AM') : ''}';
    }

    return '${time(w.start, period: (w.start < 720) != (w.end < 720))}–${time(w.end)}';
  }

  static const purple = Color(0xFF5B3F91);
  static const lavender = Color(0xFFE6DFEF);
  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    final name = p.name.isEmpty
        ? (widget.mentor ? 'Mentor' : 'Mentee')
        : p.name;
    final initials = name
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s.characters.first.toUpperCase())
        .join();
    final studies = [
      if (p.course.isNotEmpty) p.course,
      if (p.year != null) 'Year ${p.year}',
    ].join(' · ');
    final heading = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            Center(
              child: ProfilePhoto(
                key: ValueKey(p.id),
                initials: initials,
                url: p.photoUrl,
                editable: widget.edit != null,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.mentor ? 'PEER MENTOR' : 'MENTEE',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: purple,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            for (final line in [
              studies,
              p.bio,
            ].where((s) => s.trim().isNotEmpty))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  line,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF55505D)),
                ),
              ),
            if (publicProfileLink(p.socialUrl) case final link?)
              Center(
                child: TextButton.icon(
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(
                    link.host == 'github.com' ? 'GitHub Link' : link.host,
                  ),
                  onPressed: () async {
                    try {
                      if (await launchUrl(
                        link,
                        mode: LaunchMode.externalApplication,
                      )) {
                        return;
                      }
                    } catch (_) {}
                    if (context.mounted) {
                      showClinicToast(
                        context,
                        'Could not open the profile link.',
                      );
                    }
                  },
                ),
              ),
            if (widget.edit != null)
              FilledButton.tonal(
                onPressed: widget.edit,
                child: const Text('Edit profile'),
              ),
            if (widget.mentor) ...[
              const Divider(height: 36),
              Text('Expertise', style: heading),
              const SizedBox(height: 8),
              if (p.specialties.isEmpty)
                const Text('No specialties listed yet.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in p.specialties)
                      Chip(
                        label: Text(t, softWrap: true),
                        backgroundColor: lavender,
                        side: BorderSide.none,
                      ),
                  ],
                ),
              const SizedBox(height: 24),

              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xfff0ecf4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Weekly availability', style: heading),
                    const SizedBox(height: 6),
                    const Text('Philippine time · UTC+8'),
                    const SizedBox(height: 12),
                    if (p.windows.isEmpty) const Text('No hours listed.'),
                    for (int day = 1; day <= 7; day++)
                      if (p.windows.any((w) => w.day == day)) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 6),
                          child: Text(
                            const [
                              'Monday',
                              'Tuesday',
                              'Wednesday',
                              'Thursday',
                              'Friday',
                              'Saturday',
                              'Sunday',
                            ][day - 1],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        for (final w in p.windows.where((w) => w.day == day))
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              range(w),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    if (widget.addSlot != null) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            widget.addSlot!(widget.reference.weekday),
                        icon: const Icon(Icons.add),
                        label: const Text('Add a time slot'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (widget.signOut != null) ...[
              const Divider(height: 36),
              TextButton(
                onPressed: widget.signOut,
                child: const Text('Sign out'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
