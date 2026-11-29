import 'package:flutter/material.dart';

import '../appointment_detail.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/session_rating_field.dart';

class CompleteSessionPage extends StatefulWidget {
  const CompleteSessionPage(this.repository, this.room, {super.key});
  final AppointmentRepository repository;
  final AppointmentDetail room;
  @override
  State<CompleteSessionPage> createState() => _CompleteSessionPageState();
}

class _CompleteSessionPageState extends State<CompleteSessionPage> {
  final form = GlobalKey<FormState>();
  String notes = '', score = '';
  int? rating;
  bool saving = false;
  Future<void> finish() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.repository.finalize(
        widget.room.id,
        notes.trim(),
        rating!,
        remedialScore: widget.room.isStar == true && score.trim().isNotEmpty
            ? score.trim()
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
      appBar: AppBar(title: const Text('End session')),
      body: SafeArea(
        child: Form(
          key: form,
          child: AbsorbPointer(
            absorbing: saving,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  widget.room.customTopic ?? widget.room.topic,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Shared notes',
                    helperText: 'Both participants can read these in History.',
                  ),
                  minLines: 3,
                  maxLines: 8,
                  onChanged: (v) => notes = v,
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Add shared notes before ending the session.'
                      : null,
                ),
                if (widget.room.isStar == true) ...[
                  const SizedBox(height: 18),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'STAR remedial score (optional)',
                      hintText: 'e.g. 8/10',
                    ),
                    onChanged: (v) => score = v,
                  ),
                ],
                const SizedBox(height: 18),
                SessionRatingField(value: rating, onChanged: (v) => rating = v),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: saving ? null : finish,
                  child: Text(
                    saving ? 'Ending session…' : 'Save and end session',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
