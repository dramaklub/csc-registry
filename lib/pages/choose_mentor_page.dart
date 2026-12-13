import '../widgets/request_type.dart';
import '../widgets/participant_avatar.dart';
import '../widgets/request_reveal.dart';
import '../widgets/clinic_connection.dart';
import 'mentor_preview.dart';

import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';

import '../appointment_repository.dart';
import '../appointment_detail.dart';
import '../profile_options.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_theme.dart';
import '../widgets/request_sheet.dart';

class ChooseMentorPage extends StatefulWidget {
  const ChooseMentorPage({
    super.key,
    required this.repository,
    required this.onMentorChanged,
    this.initialMentor,
    required this.topic,
    required this.displayTopic,
    required this.send,
    required this.scheduled,
  });
  final String? initialMentor;
  final ValueChanged<String?> onMentorChanged;
  final AppointmentRepository repository;
  final String topic, displayTopic;
  final DateTime? scheduled;
  final Future<String> Function(String?) send;
  @override
  State<ChooseMentorPage> createState() => _ChooseMentorPageState();
}

class _ChooseMentorPageState extends State<ChooseMentorPage> {
  late Future<List<EligibleMentor>> mentors = widget.repository
      .loadMentorDirectory();
  late String? selected = widget.initialMentor;
  void selectMentor(String? id) {
    setState(() => selected = id);
    widget.onMentorChanged(id);
  }

  bool busy = false;

  Future<void> submit() async {
    if (!allowOnlineSubmit(context)) return;
    if (busy) return;
    setState(() => busy = true);
    try {
      final id = await widget.send(selected);
      if (!mounted) return;
      Navigator.pop(context, id);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        showClinicToast(
          context,
          'Unable to send your request. Check your connection and mentor selection.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return PopScope(
    canPop: !busy,
    child: busy
        ? const ClinicTransition(
            'Sending your request…',
            subtitle: 'Notifying available mentors',
          )
        : ClinicBackdrop(
            footerDots: false,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                toolbarHeight: 48,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
              ),
              body: SafeArea(
                child: FutureBuilder<List<EligibleMentor>>(
                future: mentors,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: ClinicLoader());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => setState(
                          () =>
                              mentors = widget.repository.loadMentorDirectory(),
                        ),
                        child: const Text('Unable to load mentors · Retry'),
                      ),
                    );
                  }
                  final local = clinicClock(widget.scheduled ?? DateTime.now());
                  final available = [...?snapshot.data]
                    ..sort((a, b) {
                      final aMatches = a.specialties.contains(widget.topic);
                      final bMatches = b.specialties.contains(widget.topic);
                      if (aMatches != bMatches) return aMatches ? -1 : 1;
                      final name = a.label.toLowerCase().compareTo(
                        b.label.toLowerCase(),
                      );
                      return name == 0 ? a.id.compareTo(b.id) : name;
                    });
                  final options =
                      <
                        ({
                          String? id,
                          String label,
                          String subtitle,
                          String detail,
                          String? photo,
                        })
                      >[
                        (
                          id: null,
                          label: 'Open to any mentor',
                          subtitle: '',
                          detail: '',
                          photo: null,
                        ),
                        for (final m in available)
                          (
                            id: m.id,
                            photo: m.photoUrl?.trim(),
                            label: m.name.trim().isEmpty ? 'Mentor' : m.name,
                            subtitle: [
                              if (m.course.isNotEmpty) m.course,
                              if (m.year != null) yearLabel(m.year!),
                              if (m.hasContactInfo) 'Contact info',
                            ].join(' · '),
                            detail: !m.specialties.contains(widget.topic)
                                ? ''
                                : 'Recommended',
                          ),
                      ];
                  return Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            const LinearProgressIndicator(value: 1),
                            const SizedBox(height: 24),
                            Text(
                              'Find your mentor',
                              style: RequestType.heading,
                            ),

                            const SizedBox(height: 20),
                            if (available.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: Text(
                                  'No mentor profiles are available yet.',
                                ),
                              ),
                            for (final option in options)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Material(
                                  animationDuration: Duration(
                                    milliseconds:
                                        MediaQuery.disableAnimationsOf(context)
                                        ? 0
                                        : 200,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  clipBehavior: Clip.antiAlias,
                                  color: option.id == selected
                                      ? c.surfaceSelected
                                      : Colors.transparent,
                                  child: ListTile(
                                    selected: option.id == selected,
                                    minVerticalPadding: 8,
                                    minTileHeight: 68,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    leading: option.id == null
                                        ? CircleAvatar(
                                            radius: 17,
                                            backgroundColor: c.isDark
                                                ? c.surfaceElevated
                                                : c.surfaceCard,
                                            foregroundColor: c.accent,
                                            child: const Icon(
                                              Icons.all_inclusive,
                                              size: 18,
                                            ),
                                          )
                                        : ParticipantAvatar(
                                            name: option.label,
                                            url: option.photo,
                                            radius: 17,
                                          ),
                                    title: Text(
                                      option.label,
                                      style: RequestType.control,
                                    ),
                                    subtitle: option.subtitle.isEmpty
                                        ? null
                                        : Text(
                                            option.subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: c.inkMuted,
                                            ),
                                          ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (option.detail.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.isDark
                                                  ? c.surfaceElevated
                                                  : c.surfaceCard,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              option.detail,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: c.isDark
                                                    ? c.accent
                                                    : const Color(0xff513878),
                                              ),
                                            ),
                                          ),
                                        if (option.detail.isNotEmpty)
                                          const SizedBox(width: 10),
                                        RequestReveal(
                                          key: ValueKey(option.id == selected),
                                          child: Icon(
                                            option.id == selected
                                                ? Icons.check_rounded
                                                : Icons.chevron_right_rounded,
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                    onTap: () async {
                                      if (option.id == null) {
                                        selectMentor(null);
                                        return;
                                      }
                                      final mentor = available.firstWhere(
                                        (m) => m.id == option.id,
                                      );
                                      final chosen = await showRequestSheet<bool>(
                                        context,
                                        (_) => MentorPreview(mentor, local),
                                        enableDrag: true,
                                      );
                                      if (mounted && chosen == true) {
                                        selectMentor(mentor.id);
                                      }
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        child: SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton(
                            onPressed: !options.any((o) => o.id == selected)
                                ? null
                                : submit,
                            child: const Text(
                              'Send request',
                              style: RequestType.action,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            ),
          ),
  );
  }
}
