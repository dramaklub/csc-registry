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
  const SessionHistoryPage(this.repository, this.id, this.topic, {super.key});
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
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xfff0ecf4),
      borderRadius: BorderRadius.circular(18),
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
          IconButton(
            tooltip: 'Refresh history',
            onPressed: saving ? null : reload,
            icon: const Icon(Icons.refresh),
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

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('✓ Completed'),
                const SizedBox(height: 14),
                Text(
                  widget.topic,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                FutureBuilder<AppointmentDetail?>(
                  future: detail,
                  builder: (context, s) {
                    final r = s.data;
                    if (r == null) return const SizedBox.shrink();
                    return panel(
                      'Participants',
                      Column(
                        children: [
                          for (final p in [
                            (r.menteeId, r.menteeName, false),
                            for (final m in r.mentors) (m.id, m.name, true),
                          ])
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(p.$2),
                              subtitle: Text(p.$3 ? 'Mentor' : 'Mentee'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ParticipantProfilePage(
                                    p.$1,
                                    mentor: p.$3,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                panel('Shared notes', SelectableText(h.sharedNotes)),
                if (h.isStar == true || h.remedialScore != null)
                  panel(
                    'Remedial score · STAR',
                    Text(h.remedialScore ?? 'Not recorded'),
                  ),
                panel(
                  'Shared feedback',
                  Text(
                    h.feedbackSubmitted
                        ? h.feedbackNotes ?? 'Submitted without a comment.'
                        : 'Pending mentee feedback',
                  ),
                ),
                if (!feedbackOpen)
                  panel(
                    'Your rating · Private',
                    Text(
                      h.ownRating == null
                          ? 'Not submitted'
                          : '${h.ownRating} of 5',
                    ),
                  ),
                if (h.canLeaveFeedback && !feedbackOpen)
                  FilledButton(
                    onPressed: () => setState(() => feedbackOpen = true),
                    child: const Text('Leave feedback'),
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
                              labelText: 'Shared feedback (optional)',
                            ),
                            minLines: 2,
                            maxLines: 6,
                            onChanged: (v) => comment = v,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: saving ? null : submit,
                            child: Text(
                              saving ? 'Submitting…' : 'Submit feedback',
                            ),
                          ),
                        ],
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
