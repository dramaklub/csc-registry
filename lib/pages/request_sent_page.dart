import '../widgets/participant_avatar.dart';
import '../appointment_repository.dart';
import '../widgets/handoff_layout.dart';
import '../widgets/session_outcome_banner.dart';
import '../appointment_detail.dart';
import '../appointment_feed.dart';
import 'participant_profile_page.dart';

import 'package:flutter/material.dart';

import '../widgets/clinic_feedback.dart';

class RequestSentPage extends StatefulWidget {
  const RequestSentPage({
    super.key,
    this.asSheet = false,
    required this.repository,
    this.room,
    required this.topic,
    required this.target,
    this.loadTargetName,
    required this.scheduled,
    required this.cancel,
  });
  final bool asSheet;
  final AppointmentRepository repository;
  final AppointmentDetail? room;
  final String topic, target;
  final Future<String?> Function()? loadTargetName;
  final DateTime? scheduled;
  final Future<String> Function() cancel;
  @override
  State<RequestSentPage> createState() => _RequestSentPageState();
}

class _RequestSentPageState extends State<RequestSentPage> {
  late final requestedAt = Future<DateTime?>.sync(
    () => widget.repository.loadRequestedAt(widget.room!.id),
  );
  late final targetName = widget.loadTargetName?.call();

  Widget mentorName() => FutureBuilder<String?>(
    future: targetName,
    builder: (context, snapshot) {
      final id = widget.room?.targetMentorId;
      final name = targetName == null
          ? widget.target
          : snapshot.data ??
                (snapshot.connectionState == ConnectionState.waiting
                    ? 'Loading mentor…'
                    : 'Mentor name unavailable');
      if (id == null) return Text(name);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ParticipantAvatar(
            repository: widget.repository,
            id: id,
            name: snapshot.data ?? (targetName == null ? widget.target : ''),
            radius: 16,
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(name)),
        ],
      );
    },
  );
  bool busy = false;
  Future<void> cancel() async {
    if (busy) return;
    final confirmed = await confirmClinicAction(
      context,
      title: 'Cancel this request?',
      message:
          'Your ${widget.topic} request will close and appear as cancelled in History.',
      destructive: true,
      dismissLabel: 'Keep request',
      confirmLabel: 'Cancel request',
    );
    if (!mounted || confirmed != true) return;
    setState(() => busy = true);
    try {
      await widget.cancel();
      if (mounted) {
        showClinicToast(context, 'Request cancelled.', kind: ToastKind.notice);
        Navigator.pop(context);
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
  Widget build(BuildContext context) {
    final room = widget.room;
    if (room?.status != AppointmentStatus.cancelled) {
      return PopScope(
        canPop: !busy,
        child: HandoffLayout(
          compact: widget.asSheet,
          status: 'Request sent',
          topic: 'Waiting for a mentor',
          star: false,
          children: [
            HandoffTitle(widget.topic, star: room?.isStar == true, size: 20),
            const SizedBox(height: 4),
            HandoffRow.when(Text(schedule)),
            HandoffRow('Requested mentor', mentorName()),
            if (room != null)
              FutureBuilder<DateTime?>(
                future: requestedAt,
                builder: (context, s) {
                  final date = s.data;
                  if (date == null) return const SizedBox.shrink();
                  return HandoffRow.requested(
                    Text(
                      '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}',
                    ),
                  );
                },
              ),
            if ((room?.courseCode ?? '').isNotEmpty ||
                (room?.professorName ?? '').isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Request details'),
                children: [
                  if (room?.courseCode case final String code
                      when code.isNotEmpty)
                    HandoffRow('Course', Text(code)),
                  if (room?.professorName case final String name
                      when name.isNotEmpty)
                    HandoffRow('Professor', Text(name)),
                ],
              ),
          ],
          actions: [
            FilledButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Back to home'),
            ),
            OutlinedButton(
              onPressed: busy ? null : cancel,
              child: Text(busy ? 'Cancelling…' : 'Cancel request'),
            ),
          ],
        ),
      );
    }
    return HandoffLayout(
      status: 'Request details',
      topic: widget.topic,
      star: room?.isStar == true,
      children: [
        const SessionOutcomeBanner(cancelled: true),
        HandoffRow.when(Text(schedule)),
        HandoffRow('Mentor', mentorName()),
        if (room?.courseCode case final String code when code.isNotEmpty)
          HandoffRow('Course', Text(code)),
        if (room?.professorName case final String name when name.isNotEmpty)
          HandoffRow('Professor', Text(name)),
        for (final p in [
          (room!.menteeId, room.menteeName, false),
          for (final m in room.mentors) (m.id, m.name, true),
        ])
          ListTile(
            leading: ParticipantAvatar(
              repository: widget.repository,
              id: p.$1,
              name: p.$2,
            ),
            title: Text(p.$2),
            subtitle: Text(p.$3 ? 'Mentor' : 'Mentee'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ParticipantProfilePage(p.$1, mentor: p.$3),
              ),
            ),
          ),
      ],
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to History'),
        ),
      ],
    );
  }
}
