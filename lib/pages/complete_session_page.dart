import '../widgets/clinic_connection.dart';
import 'package:flutter/material.dart';

import '../appointment_detail.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/session_rating_field.dart';

class SessionNotesDraft {
  String notes = '', score = '';
  int? rating;
}

class CompleteSessionPage extends StatefulWidget {
  const CompleteSessionPage(
    this.repository,
    this.room, {
    super.key,
    this.draft,
  });
  final AppointmentRepository repository;
  final AppointmentDetail room;
  final SessionNotesDraft? draft;
  @override
  State<CompleteSessionPage> createState() => _CompleteSessionPageState();
}

class _CompleteSessionPageState extends State<CompleteSessionPage> {
  final form = GlobalKey<FormState>();
  late final draft = widget.draft ?? SessionNotesDraft();
  late final scoreController = TextEditingController(text: draft.score);
  @override
  void dispose() {
    scoreController.dispose();
    super.dispose();
  }

  bool saving = false;
  Future<void> finish() async {
    if (!allowOnlineSubmit(context)) return;
    if (saving || !form.currentState!.validate()) return;
    final confirmed = await confirmClinicAction(
      context,
      title: 'End this session?',
      message: 'Your shared notes will be saved. The mentee can then leave feedback.',
      dismissLabel: 'Keep editing',
      confirmLabel: 'End session',
    );
    if (!mounted || confirmed != true || saving) return;
    if (!allowOnlineSubmit(context)) return;
    setState(() => saving = true);
    try {
      await widget.repository.finalize(
        widget.room.id,
        draft.notes.trim(),
        draft.rating!,
        remedialScore:
            widget.room.isStar == true && draft.score.trim().isNotEmpty
            ? draft.score.trim()
            : null,
      );
    } catch (_) {
      if (!mounted) return;
      // A lost response can follow a committed completion.
      bool completed = false;
      try {
        completed =
            await widget.repository.loadSessionHistory(widget.room.id) != null;
      } catch (_) {}
      if (!mounted) return;
      if (!completed) {
        setState(() => saving = false);
        showClinicToast(
          context,
          'Could not confirm completion. Your entries are here to retry.',
        );
        return;
      }
    }
    if (mounted) {
      showClinicToast(context, 'Session completed.', kind: ToastKind.success);
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      backgroundColor: const Color(0xfffaf9f6),
      appBar: AppBar(title: const Text('Complete session')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: saving ? null : finish,
            child: Text(saving ? 'Ending session…' : 'Save and end session'),
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: AbsorbPointer(
            absorbing: saving,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.room.customTopic ?? widget.room.topic,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    if (widget.room.isStar == true)
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Chip(
                          label: Text('STAR'),
                          backgroundColor: Color(0xffffdf78),
                        ),
                      ),
                  ],
                ),
                Text('Mentee · ${widget.room.menteeName}'),
                const SizedBox(height: 20),
                TextFormField(
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                    labelText: 'Mentor’s notes',
                    helperText: 'Both participants can read these in History.',
                  ),
                  minLines: 3,
                  maxLines: 8,
                  initialValue: draft.notes,
                  onChanged: (v) => draft.notes = v,
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Add shared notes before ending the session.'
                      : null,
                ),
                SessionRatingField(
                  value: draft.rating,
                  onChanged: (v) => draft.rating = v,
                ),
                if (widget.room.isStar == true) ...[
                  const SizedBox(height: 18),
                  TextFormField(
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                      labelText: 'STAR remedial score (optional)',
                      hintText: 'e.g. 8/10',
                    ),
                    controller: scoreController,
                    onChanged: (v) => setState(() => draft.score = v),
                  ),
                  if (draft.score.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        scoreController.clear();
                        setState(() => draft.score = '');
                      },
                      child: const Text('Remove score'),
                    ),
                ],
                const SizedBox(height: 18),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
