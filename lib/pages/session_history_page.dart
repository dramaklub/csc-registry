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
      setState(() => saving = false);
      showClinicToast(context, 'Feedback recorded.', kind: ToastKind.success);
      reload();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Session history'),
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
            final heading = Theme.of(context).textTheme.titleMedium;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  widget.topic,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                Text('Shared notes', style: heading),
                SelectableText(h.sharedNotes),
                if (h.isStar == true || h.remedialScore != null) ...[
                  const Divider(height: 32),
                  Text('STAR session', style: heading),
                  Text('Remedial score: ${h.remedialScore ?? 'Not recorded'}'),
                ],
                if (h.ownRating != null) ...[
                  const SizedBox(height: 12),
                  Text('Your rating: ${h.ownRating}/5'),
                ],
                const Divider(height: 32),
                Text('Mentee feedback', style: heading),
                if (h.canLeaveFeedback)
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
                  )
                else
                  Text(
                    h.feedbackSubmitted
                        ? h.feedbackNotes ??
                              'Feedback submitted without a comment.'
                        : 'Awaiting mentee feedback.',
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
