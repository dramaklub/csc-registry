import '../widgets/handoff_layout.dart';
import '../widgets/clinic_connection.dart';

import 'package:flutter/material.dart';
import '../widgets/clinic_backdrop.dart';

import '../appointment_detail.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_theme.dart';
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
      message:
          'Your notes will be shared with ${widget.room.menteeName.trim().isEmpty ? "the mentee" : widget.room.menteeName.trim()}. They can then leave feedback on ${widget.room.customTopic ?? widget.room.topic}.',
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
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final fieldFill = c.isDark ? c.surfaceSoft : Colors.white;
    return PopScope(
    canPop: !saving,
    child: ClinicBackdrop(
      footerDots: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          toolbarHeight: 48,
        ),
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
                Text(
                  'Complete session',
                  style: TextStyle(
                    color: c.accentMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                HandoffTitle(
                  widget.room.customTopic ?? widget.room.topic,
                  star: widget.room.isStar == true,
                ),
                const SizedBox(height: 6),
                Text('Mentee · ${widget.room.menteeName}'),
                const SizedBox(height: 20),
                TextFormField(
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: fieldFill,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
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
                const SizedBox(height: 20),
                SessionRatingField(
                  label: "Rate your mentee",
                  value: draft.rating,
                  onChanged: (v) => draft.rating = v,
                ),
                if (widget.room.isStar == true) ...[
                  const SizedBox(height: 18),
                  TextFormField(
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: fieldFill,
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                      ),
                      labelText: 'STAR remedial score (optional)',
                      hintText: 'e.g. 8/10',
                    ),
                    controller: scoreController,
                    onChanged: (v) => setState(() => draft.score = v),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      ),
    ),
  );
  }
}
