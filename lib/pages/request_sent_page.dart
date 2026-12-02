import '../appointment_detail.dart';
import '../appointment_feed.dart';
import 'participant_profile_page.dart';

import 'package:flutter/material.dart';

import '../widgets/clinic_feedback.dart';

class RequestSentPage extends StatefulWidget {
  const RequestSentPage({
    super.key,
    this.embedded = false,
    this.room,
    required this.topic,
    required this.target,
    this.loadTargetName,
    required this.scheduled,
    required this.cancel,
  });
  final bool embedded;
  final AppointmentDetail? room;
  final String topic, target;
  final Future<String?> Function()? loadTargetName;
  final DateTime? scheduled;
  final Future<String> Function() cancel;
  @override
  State<RequestSentPage> createState() => _RequestSentPageState();
}

class _RequestSentPageState extends State<RequestSentPage> {
  late final targetName = widget.loadTargetName?.call();

  Widget mentorName() => targetName == null
      ? Text(widget.target)
      : FutureBuilder<String?>(
          future: targetName,
          builder: (_, snapshot) => Text(
            snapshot.connectionState == ConnectionState.waiting
                ? 'Loading mentor…'
                : snapshot.data ?? 'Mentor name unavailable',
          ),
        );
  bool busy = false;
  Future<void> cancel() async {
    if (busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Cancel this request?'),
        content: Text('“${widget.topic}” will appear as cancelled in history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Keep request'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => busy = true);
    try {
      await widget.cancel();
      if (mounted) {
        showClinicToast(context, 'Request cancelled.', kind: ToastKind.notice);
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        showClinicToast(
          context,
          'Unable to cancel the request. Check its status on Home.',
        );
      }
    }
  }

  String get schedule {
    final date = widget.scheduled;
    return date == null
        ? 'ASAP'
        : '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      backgroundColor: const Color(0xfffaf9f6),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.room == null ||
                  widget.room?.status == AppointmentStatus.cancelled)
                FilledButton(
                  onPressed: busy ? null : () => Navigator.pop(context, true),
                  child: Text(
                    widget.room?.status == AppointmentStatus.cancelled
                        ? 'Back to History'
                        : 'Back to home',
                  ),
                ),
              if (widget.room?.status != AppointmentStatus.cancelled)
                FilledButton.tonal(
                  onPressed: busy ? null : cancel,
                  child: Text(busy ? 'Cancelling…' : 'Cancel request'),
                ),
            ],
          ),
        ),
      ),
      appBar: widget.embedded
          ? null
          : AppBar(title: const Text('Request sent'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.room case final r?) ...[
              Text(
                r.status == AppointmentStatus.cancelled
                    ? 'Cancelled'
                    : '◷ Pending',
                style: TextStyle(
                  color: r.status == AppointmentStatus.cancelled
                      ? const Color(0xffa83e50)
                      : const Color(0xff5b3f91),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.topic,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              Text(
                'Participants',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final p in [
                (r.menteeId, r.menteeName, false),
                for (final m in r.mentors) (m.id, m.name, true),
              ])
                ListTile(
                  title: Text(p.$2),
                  subtitle: Text(p.$3 ? 'Mentor' : 'Mentee'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ParticipantProfilePage(p.$1, mentor: p.$3),
                    ),
                  ),
                ),
              Card(
                color: const Color(0xFFF0ECF4),
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Request details',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('Topic · ${r.topic}'),
                      Text('Schedule · $schedule'),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Mentor'),
                        subtitle: mentorName(),
                      ),
                      if (r.courseCode != null)
                        Text('Course · ${r.courseCode}'),
                      if (r.professorName != null)
                        Text('Professor · ${r.professorName}'),
                    ],
                  ),
                ),
              ),
            ] else
              Card(
                color: const Color(0xFFEEE7F5),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(Icons.schedule, color: Color(0xFF5B3F91)),
                      const SizedBox(height: 12),
                      Text(
                        'Waiting for a mentor',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.room == null) ...[
              ListTile(
                title: const Text('Topic'),
                subtitle: Text(widget.topic),
              ),
              ListTile(
                title: const Text('When'),
                subtitle: Text(
                  widget.scheduled == null
                      ? 'ASAP'
                      : '${MaterialLocalizations.of(context).formatMediumDate(widget.scheduled!)} · ${TimeOfDay.fromDateTime(widget.scheduled!).format(context)}',
                ),
              ),
              ListTile(title: const Text('Mentor'), subtitle: mentorName()),
            ],
          ],
        ),
      ),
    ),
  );
}
