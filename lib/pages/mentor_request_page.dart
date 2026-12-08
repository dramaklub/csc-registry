import '../widgets/participant_avatar.dart';
import '../widgets/request_sheet.dart';
import 'session_room_page.dart';
import '../widgets/handoff_layout.dart';
import 'participant_profile_page.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../appointment_feed.dart';
import '../appointment_detail.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';

String clinicTime(BuildContext context, DateTime? date) {
  if (date == null) return 'ASAP';
  final local = date.toLocal();
  return '${MaterialLocalizations.of(context).formatMediumDate(local)} · ${TimeOfDay.fromDateTime(local).format(context)}';
}

Future<void> showMentorRequest(
  BuildContext context,
  AppointmentRepository repository,
  AppointmentSummary item,
) async {
  final confirmed = await showRequestSheet<bool>(
    context,
    (_) => MentorRequestPage(repository, item),
  );
  if (confirmed == true && context.mounted) {
    showClinicToast(context, 'Mentorship confirmed.', kind: ToastKind.success);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SessionRoomPage(repository, item.id)),
    );
  }
}

class MentorRequestPage extends StatefulWidget {
  const MentorRequestPage(this.repository, this.item, {super.key});
  final AppointmentRepository repository;
  final AppointmentSummary item;
  @override
  State<MentorRequestPage> createState() => _MentorRequestPageState();
}

class _MentorRequestPageState extends State<MentorRequestPage> {
  final refresh = StreamController<void>.broadcast();
  late final detail = widget.repository.watchDetail(
    widget.item.id,
    refresh: refresh.stream,
  );
  @override
  void dispose() {
    refresh.close();
    super.dispose();
  }

  bool busy = false;
  Future<void> claim() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.repository.claim(widget.item.id);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          refresh.add(null);
        });
        showClinicToast(
          context,
          'Could not claim this request. Checking its current status.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .86,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StreamBuilder<AppointmentDetail?>(
                stream: detail,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: ClinicLoader());
                  }
                  if (snap.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => refresh.add(null),
                        child: const Text('Unable to load request · Retry'),
                      ),
                    );
                  }
                  final room = snap.data;
                  if (room == null) {
                    return const Center(
                      child: Text('This request is no longer available.'),
                    );
                  }
                  final title = room.status == AppointmentStatus.pending
                      ? (room.targetMentorId == null
                            ? 'Open to everyone'
                            : 'Requested you')
                      : room.status == AppointmentStatus.inProgress
                      ? 'Session in progress'
                      : room.status == AppointmentStatus.accepted
                      ? 'Mentor confirmed'
                      : room.status.name;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xff654781),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      HandoffTitle(
                        room.customTopic ?? room.topic,
                        star: room.isStar == true,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ParticipantAvatar(
                          repository: widget.repository,
                          id: room.menteeId,
                          name: room.menteeName,
                        ),
                        title: Text(
                          room.menteeName.trim().isEmpty
                              ? 'Mentee'
                              : room.menteeName,
                        ),
                        subtitle: const Text('Mentee'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ParticipantProfilePage(
                              room.menteeId,
                              mentor: false,
                            ),
                          ),
                        ),
                      ),
                      HandoffRow.when(
                        Text(clinicTime(context, room.scheduledAt)),
                      ),
                      if (room.courseCode case final String code
                          when code.isNotEmpty)
                        HandoffRow('Course', Text(code)),
                      if (room.professorName case final String name
                          when name.isNotEmpty)
                        HandoffRow('Professor', Text(name)),
                      HandoffRow.requested(
                        Text(clinicTime(context, widget.item.createdAt)),
                      ),
                      const SizedBox(height: 16),
                      if (room.canClaim)
                        FilledButton(
                          onPressed: busy ? null : claim,
                          child: Text(
                            busy ? 'Confirming…' : 'Confirm mentorship',
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Back to lobby'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
