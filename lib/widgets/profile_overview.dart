import 'package:url_launcher/url_launcher.dart';

import 'clinic_feedback.dart';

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
  late int day =
      widget.person.windows.any((w) => w.day == widget.reference.weekday)
      ? widget.reference.weekday
      : List.generate(
          7,
          (i) => (widget.reference.weekday - 1 + i) % 7 + 1,
        ).firstWhere(
          (d) => widget.person.windows.any((w) => w.day == d),
          orElse: () => widget.reference.weekday,
        );
  String clock(int value) =>
      TimeOfDay(hour: value ~/ 60, minute: value % 60).format(context);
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
    final dates = List.generate(
      7,
      (i) => DateTime.utc(
        widget.reference.year,
        widget.reference.month,
        widget.reference.day + i,
      ),
    );
    final windows = p.windows.where((w) => w.day == day);
    final heading = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            Center(
              child: CircleAvatar(
                radius: 58,
                backgroundColor: purple,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            for (final line in [
              studies,
              p.bio,
              widget.email ?? '',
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
                  label: Text(link.host),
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
              Center(
                child: TextButton.icon(
                  onPressed: widget.edit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit profile'),
                ),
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
                        label: Text(t),
                        backgroundColor: lavender,
                        side: BorderSide.none,
                      ),
                  ],
                ),
              const SizedBox(height: 24),
              Text('Availability schedule', style: heading),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: lavender,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 5,
                        children: [
                          for (final date in dates)
                            Semantics(
                              selected: date.weekday == day,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(42, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  backgroundColor: date.weekday == day
                                      ? purple
                                      : Colors.white70,
                                  foregroundColor: date.weekday == day
                                      ? Colors.white
                                      : purple,
                                ),
                                onPressed: () =>
                                    setState(() => day = date.weekday),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      [
                                        'Mon',
                                        'Tue',
                                        'Wed',
                                        'Thu',
                                        'Fri',
                                        'Sat',
                                        'Sun',
                                      ][date.weekday - 1],
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    Text(
                                      date.day.toString(),
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      MaterialLocalizations.of(context).formatFullDate(
                        dates.firstWhere((d) => d.weekday == day),
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Text('Recurring hours · Philippine time'),
                    const SizedBox(height: 6),
                    if (windows.isEmpty)
                      const Text('No hours listed.')
                    else
                      for (final w in windows)
                        Text('${clock(w.start)} – ${clock(w.end)}'),
                    if (widget.addSlot != null) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => widget.addSlot!(day),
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
