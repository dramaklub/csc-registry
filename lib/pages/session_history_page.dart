import '../widgets/participant_avatar.dart';
import '../widgets/handoff_layout.dart';
import '../widgets/clinic_connection.dart';
import '../widgets/session_outcome_banner.dart';

import 'participant_profile_page.dart';
import '../appointment_detail.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../appointment_repository.dart';
import '../session_history.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_theme.dart';
import '../widgets/session_rating_field.dart';

class SessionHistoryPage extends StatefulWidget {
  const SessionHistoryPage(
    this.repository,
    this.id,
    this.topic, {
    super.key,
    this.mentor = false,
    this.embedded = false,
  });
  final bool mentor, embedded;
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
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: ClinicColors.of(context).divider),
      ),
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
  String formatTime(BuildContext context, DateTime? value) {
    if (value == null) return 'Not recorded';
    final local = value.toLocal();
    return '${MaterialLocalizations.of(context).formatMediumDate(local)} · ${TimeOfDay.fromDateTime(local).format(context)}';
  }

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
    child: ClinicBackdrop(
      enabled: !widget.embedded,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: widget.embedded
            ? null
            : AppBar(
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                toolbarHeight: 48,
                centerTitle: true,
                title: const Text('Session Log'),
                actions: const [
                  Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: ClinicBrandMark(size: 32),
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
                    padding: EdgeInsets.fromLTRB(
                      20,
                      feedbackOpen ? 20 : 8,
                      20,
                      20,
                    ),
                    children: [
                      if (feedbackOpen)
                        Text(
                          'Session feedback',
                          style: TextStyle(
                            color: ClinicColors.of(context).accentMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (!feedbackOpen)
                        const SessionOutcomeBanner(cancelled: false),

                      SizedBox(height: feedbackOpen ? 28 : 8),
                      FutureBuilder<AppointmentDetail?>(
                        future: detail,
                        builder: (context, s) {
                          final r = s.data;
                          if (r == null) {
                            if (!feedbackOpen) return const SizedBox.shrink();
                            return Text(
                              widget.topic,
                              style: Theme.of(context).textTheme.headlineMedium,
                            );
                          }
                          final date = r.scheduledAt?.toLocal();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (feedbackOpen)
                                HandoffTitle(
                                  r.customTopic ?? r.topic,
                                  star: h.isStar == true,
                                ),
                              if (feedbackOpen && r.mentors.isNotEmpty)
                                Text(
                                  'Mentor · ${r.mentors.firstWhere((m) => m.isPrimary, orElse: () => r.mentors.first).name}',
                                ),
                              if (feedbackOpen && date != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}',
                                  ),
                                ),
                              if (feedbackOpen) const SizedBox(height: 20),
                              if (!feedbackOpen)
                                ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  title: Text(
                                    'Participants · ${r.mentors.length + 1}',
                                  ),
                                  children: [
                                    for (final p in [
                                      for (final m in r.mentors)
                                        (m.id, m.name, true),
                                      (r.menteeId, r.menteeName, false),
                                    ])
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: ParticipantAvatar(
                                          repository: widget.repository,
                                          id: p.$1,
                                          name: p.$2,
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
                      if (feedbackOpen)
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text('Mentor’s notes'),
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: SelectableText(h.sharedNotes),
                            ),
                          ],
                        )
                      else
                        panel('Mentor’s notes', SelectableText(h.sharedNotes)),
                      if (!feedbackOpen &&
                          (h.isStar == true || h.remedialScore != null))
                        panel(
                          'Remedial score · STAR',
                          Text(h.remedialScore ?? 'Not recorded'),
                        ),
                      if (!feedbackOpen && h.feedbackSubmitted)
                        panel(
                          widget.mentor ? 'Mentee’s notes' : 'Your notes',
                          Text(
                            h.feedbackNotes ?? 'Submitted without a comment.',
                          ),
                        ),
                      if (!feedbackOpen)
                        panel(
                          'Your rating',
                          h.ownRating == null
                              ? const Text('Not submitted')
                              : SessionRatingStars(value: h.ownRating),
                        ),
                      if (!feedbackOpen)
                        panel(
                          'Request details',
                          Column(
                            children: [
                              HandoffRow('Topic', Text(widget.topic)),
                              for (final item in [
                                ('Requested at', h.requestedAt),
                                ('Started at', h.startedAt),
                                ('Ended at', h.endedAt),
                              ])
                                HandoffRow(
                                  item.$1,
                                  Text(formatTime(context, item.$2)),
                                ),
                            ],
                          ),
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
                                  label: "Rate your mentor",
                                  value: rating,
                                  onChanged: (v) => rating = v,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  initialValue: comment,
                                  decoration: InputDecoration(
                                    labelText: 'Your notes (optional)',
                                    helperText:
                                        'Shared with your mentor in History.',
                                    filled: true,
                                    fillColor: ClinicColors.of(context).isDark
                                        ? ClinicColors.of(context).surfaceSoft
                                        : Colors.white,
                                    border: const OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(14),
                                      ),
                                    ),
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
    ),
  );
}
