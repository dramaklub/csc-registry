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
import '../widgets/clinic_motion.dart';
import '../widgets/clinic_theme.dart';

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
                  final Widget content;
                  if (snap.connectionState == ConnectionState.waiting) {
                    content = const RequestSheetSkeleton(
                      key: ValueKey('loading'),
                    );
                  } else if (snap.hasError) {
                    content = RequestSheetMessage(
                      key: const ValueKey('error'),
                      title: 'Couldn’t load this request',
                      message: 'Check your connection and try again.',
                      primaryLabel: 'Try again',
                      onPrimary: () => refresh.add(null),
                    );
                  } else {
                    final room = snap.data;
                    if (room == null) {
                      content = const RequestSheetMessage(
                        key: ValueKey('unavailable'),
                        title: 'Request unavailable',
                        message:
                            'This request is no longer available. It may have been cancelled or claimed by another mentor.',
                      );
                    } else if (room.status == AppointmentStatus.cancelled) {
                      content = const RequestSheetMessage(
                        key: ValueKey('cancelled'),
                        title: 'Request cancelled',
                        message:
                            'The mentee cancelled this request before it was confirmed.',
                      );
                    } else if (!room.canClaim &&
                        (room.status == AppointmentStatus.accepted ||
                            room.status == AppointmentStatus.inProgress)) {
                      content = const RequestSheetMessage(
                        key: ValueKey('claimed'),
                        title: 'Request already claimed',
                        message:
                            'Another mentor has already confirmed this request.',
                      );
                    } else if (room.status == AppointmentStatus.completed) {
                      content = const RequestSheetMessage(
                        key: ValueKey('completed'),
                        title: 'Session completed',
                        message: 'This request has already been completed.',
                      );
                    } else {
                      final title = room.status == AppointmentStatus.pending
                          ? (room.targetMentorId == null
                                ? 'Open to everyone'
                                : 'Requested you')
                          : room.status == AppointmentStatus.inProgress
                          ? 'Session in progress'
                          : room.status == AppointmentStatus.accepted
                          ? 'Mentor confirmed'
                          : room.status.name;
                      content = Column(
                        key: ValueKey('loaded-${room.id}-${room.status.name}'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: ClinicColors.of(context).accentMuted,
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
                    }
                  }
                  return ClinicReveal(animateSize: true, child: content);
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
