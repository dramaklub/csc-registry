import '../widgets/clinic_connection.dart';
import '../widgets/session_outcome_banner.dart';

import 'package:flutter_svg/flutter_svg.dart';

import 'participant_profile_page.dart';
import '../appointment_detail.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../appointment_repository.dart';
import '../session_history.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/session_rating_field.dart';

class SessionHistoryPage extends StatefulWidget {
  const SessionHistoryPage(
    this.repository,
    this.id,
    this.topic, {
    super.key,
    this.mentor = false,
  });
  final bool mentor;
  final AppointmentRepository repository;
  final String id, topic;
  @override
  State<SessionHistoryPage> createState() => _SessionHistoryPageState();
}

class _SessionHistoryPageState extends State<SessionHistoryPage> {
  final refresh = StreamController<void>.broadcast();
  late final history = widget.repository.watchHistory(
    widget.id,
    refresh.stream,
  );
  @override
  void dispose() {
    refresh.close();
    super.dispose();
  }

  bool feedbackOpen = false;
  late final detail = widget.repository.loadDetail(widget.id);
  Widget panel(String title, Widget body) => Container(
    margin: const EdgeInsets.only(bottom: 24),
    padding: const EdgeInsets.only(bottom: 20),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xffe6e1ea))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        body,
      ],
    ),
  );
  final form = GlobalKey<FormState>();
  int? rating;
  String comment = '';
  bool saving = false;
  void reload() => refresh.add(null);
  Future<void> submit() async {
    if (!allowOnlineSubmit(context)) return;
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.repository.feedback(
        widget.id,
        rating!,
        notes: comment.trim(),
      );
    } catch (_) {
      if (!mounted) return;
      bool recorded = false;
      try {
        recorded =
            (await widget.repository.loadSessionHistory(widget.id))
                ?.feedbackSubmitted ==
            true;
      } catch (_) {}
      if (!mounted) return;
      if (!recorded) {
        setState(() => saving = false);
        showClinicToast(
          context,
          'Could not confirm feedback. Please try again.',
        );
        return;
      }
    }
    if (mounted) {
      setState(() {
        saving = false;
        feedbackOpen = false;
      });
      showClinicToast(context, 'Feedback recorded.', kind: ToastKind.success);
      reload();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      backgroundColor: const Color(0xfffaf9f6),
      appBar: AppBar(
        title: Text(feedbackOpen ? 'Session feedback' : 'Session detail'),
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
      ),
      body: SafeArea(
        child: StreamBuilder<SessionHistory?>(
          stream: history,
          builder: (context, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const Center(child: ClinicLoader());
            }
            if (s.hasError) {
              return Center(
                child: TextButton(
                  onPressed: reload,
                  child: const Text('Unable to load history · Retry'),
                ),
              );
            }
            final h = s.data;
            if (h == null) {
              return const Center(
                child: Text('No completed session record is available.'),
              );
            }

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const SessionOutcomeBanner(cancelled: false),

                      const SizedBox(height: 20),
                      FutureBuilder<AppointmentDetail?>(
                        future: detail,
                        builder: (context, s) {
                          final r = s.data;
                          if (r == null) {
                            return Text(
                              widget.topic,
                              style: Theme.of(context).textTheme.headlineMedium,
                            );
                          }
                          final date = r.scheduledAt?.toLocal();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      r.topic,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                  if (h.isStar == true)
                                    const Chip(
                                      label: Text('STAR'),
                                      backgroundColor: Color(0xffffdf78),
                                    ),
                                ],
                              ),
                              if (r.customTopic?.trim().isNotEmpty == true)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    r.customTopic!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                              if (date != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}',
                                  ),
                                ),
                              const SizedBox(height: 20),
                              if (!feedbackOpen)
                                Text(
                                  'Participants',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              if (!feedbackOpen)
                                Column(
                                  children: [
                                    for (final p in [
                                      for (final m in r.mentors)
                                        (m.id, m.name, true),
                                      (r.menteeId, r.menteeName, false),
                                    ])
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: CircleAvatar(
                                          backgroundColor: const Color(
                                            0xff5b3f91,
                                          ),
                                          foregroundColor: Colors.white,
                                          child: Text(
                                            p.$2
                                                .trim()
                                                .split(RegExp(r'\s+'))
                                                .where((s) => s.isNotEmpty)
                                                .take(2)
                                                .map(
                                                  (s) => s.characters.first
                                                      .toUpperCase(),
                                                )
                                                .join(),
                                          ),
                                        ),
                                        title: Text(p.$2),
                                        subtitle: Text(
                                          p.$3 ? 'Mentor' : 'Mentee',
                                        ),
                                        trailing: const Icon(
                                          Icons.chevron_right,
                                        ),
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ParticipantProfilePage(
                                                  p.$1,
                                                  mentor: p.$3,
                                                ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              const SizedBox(height: 14),
                            ],
                          );
                        },
                      ),
                      panel('Mentor’s notes', SelectableText(h.sharedNotes)),
                      if (!feedbackOpen &&
                          (h.isStar == true || h.remedialScore != null))
                        panel(
                          'Remedial score · STAR',
                          Text(h.remedialScore ?? 'Not recorded'),
                        ),
                      if (!feedbackOpen)
                        panel(
                          widget.mentor ? 'Mentee’s notes' : 'Your notes',
                          Text(
                            h.feedbackSubmitted
                                ? h.feedbackNotes ??
                                      'Submitted without a comment.'
                                : 'Pending mentee feedback',
                          ),
                        ),
                      if (!feedbackOpen)
                        panel(
                          'Your rating · Private',
                          h.ownRating == null
                              ? const Text('Not submitted')
                              : SessionRatingStars(value: h.ownRating),
                        ),
                      if (h.canLeaveFeedback && feedbackOpen)
                        Form(
                          key: form,
                          child: AbsorbPointer(
                            absorbing: saving,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 12),
                                SessionRatingField(
                                  value: rating,
                                  onChanged: (v) => rating = v,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  initialValue: comment,
                                  decoration: const InputDecoration(
                                    labelText: 'Your notes (optional)',
                                  ),
                                  minLines: 2,
                                  maxLines: 6,
                                  onChanged: (v) => comment = v,
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (h.canLeaveFeedback)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: saving
                            ? null
                            : feedbackOpen
                            ? submit
                            : () => setState(() => feedbackOpen = true),
                        child: Text(
                          saving
                              ? 'Submitting…'
                              : feedbackOpen
                              ? 'Submit feedback'
                              : 'Leave feedback',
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
  );
}
