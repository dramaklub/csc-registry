import 'profile_type.dart';

import 'package:url_launcher/url_launcher.dart';

import 'clinic_feedback.dart';
import 'clinic_theme.dart';
import 'profile_photo.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../appointment_detail.dart';
import '../profile_options.dart';

class ProfileOverview extends StatefulWidget {
  const ProfileOverview({
    super.key,
    required this.person,
    required this.reference,
    this.mentor = true,
    this.email,
    this.edit,
    this.signOut,
  });
  final EligibleMentor person;
  final DateTime reference;
  final bool mentor;
  final String? email;
  final VoidCallback? edit, signOut;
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

  Future<void> _openExternal(Uri uri, String errorMessage) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) showClinicToast(context, errorMessage);
  }

  Future<void> _copy(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      showClinicToast(context, '$label copied.', kind: ToastKind.notice);
    }
  }

  Widget _contactRow(
    ClinicColors c, {
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
    VoidCallback? onCopy,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: c.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.fromLTRB(14, 2, 6, 2),
        leading: Icon(icon, size: 20, color: c.accent),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: c.inkMuted,
          ),
        ),
        subtitle: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: c.ink,
          ),
        ),
        trailing: SizedBox(
          width: 40,
          height: 40,
          child: onCopy == null
              ? Center(
                  child: Icon(
                    Icons.open_in_new_rounded,
                    size: 17,
                    color: c.accent,
                  ),
                )
              : IconButton(
                  tooltip: 'Copy $label',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 40,
                    height: 40,
                  ),
                  icon: Icon(Icons.copy_rounded, size: 17, color: c.accent),
                  onPressed: onCopy,
                ),
        ),
        onTap: onTap,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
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
      if (p.year != null) yearLabel(p.year!),
    ].join(' · ');
    final heading = ProfileType.sectionOf(context);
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
              name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: c.ink,
              ),
            ),
            if (studies.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  studies,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: c.isDark ? c.inkMuted : const Color(0xFF55505D),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (widget.edit != null)
              Center(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(136, 46),
                    backgroundColor: c.isDark
                        ? c.surfaceElevated
                        : const Color(0xFFF0ECF4),
                    foregroundColor: c.accent,
                  ),
                  onPressed: widget.edit,
                  child: const Text('Edit profile'),
                ),
              ),
            const Divider(height: 32),
            if (p.bio.trim().isNotEmpty) ...[
              Text('About', style: heading),
              const SizedBox(height: 6),
              Text(p.bio),
            ],
            if (p.hasContactInfo) ...[
              if (p.bio.trim().isNotEmpty) const SizedBox(height: 22),
              Text('Contact & links', style: heading),
              const SizedBox(height: 10),
              if (p.contactEmail.isNotEmpty)
                _contactRow(
                  c,
                  icon: Icons.mail_outline_rounded,
                  label: 'Email',
                  value: p.contactEmail,
                  onTap: () => _openExternal(
                    Uri(scheme: 'mailto', path: p.contactEmail),
                    'Could not open email app.',
                  ),
                  onCopy: () => _copy(p.contactEmail, 'Email'),
                ),
              if (p.contactNumber.isNotEmpty)
                _contactRow(
                  c,
                  icon: Icons.phone_outlined,
                  label: 'Contact number',
                  value: p.contactNumber,
                  onTap: () => _openExternal(
                    Uri(scheme: 'tel', path: p.contactNumber),
                    'Could not open phone dialer.',
                  ),
                  onCopy: () => _copy(p.contactNumber, 'Contact number'),
                ),
              for (final raw in p.socialLinks)
                if (publicProfileLink(raw) case final link?)
                  _contactRow(
                    c,
                    icon: Icons.link_rounded,
                    label: contactLinkLabel(link),
                    value: link.path.length > 1
                        ? '${link.host.replaceFirst(RegExp(r'^www\.'), '')}${link.path}'
                        : link.host.replaceFirst(RegExp(r'^www\.'), ''),
                    onTap: () => _openExternal(
                      link,
                      'Could not open the profile link.',
                    ),
                  ),
            ],

            if (widget.mentor) ...[
              const SizedBox(height: 22),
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
                        label: Text(
                          expertiseOptions[t] ?? t,
                          softWrap: true,
                          style: TextStyle(color: c.ink),
                        ),
                        backgroundColor: c.isDark
                            ? c.surfaceElevated
                            : const Color(0xFFE6DFEF),
                        side: BorderSide.none,
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.isDark ? c.surfaceCard : const Color(0xFFF0ECF4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Weekly availability', style: heading),
                    const SizedBox(height: 6),
                    Text(
                      'Philippine time · UTC+8',
                      style: TextStyle(color: c.inkMuted),
                    ),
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
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        for (final w in p.windows.where((w) => w.day == day))
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.isDark ? c.surfaceElevated : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              range(w),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ),
                      ],
                  ],
                ),
              ),
            ],
            if (widget.signOut != null) ...[
              const Divider(height: 36),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: c.signOutBg,
                  foregroundColor: c.signOutInk,
                  side: BorderSide(color: c.signOutBorder, width: 1.4),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: widget.signOut,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Sign out'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
