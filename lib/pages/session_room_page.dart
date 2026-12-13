import '../widgets/participant_avatar.dart';
import '../widgets/request_sheet.dart';
import '../widgets/handoff_layout.dart';
import '../widgets/request_reveal.dart';
import '../widgets/session_clock.dart';

import 'dart:async';

import 'request_sent_page.dart';
import 'participant_profile_page.dart';

import 'session_history_page.dart';
import 'complete_session_page.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../appointment_detail.dart';
import '../appointment_feed.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_motion.dart';
import '../widgets/clinic_theme.dart';

Future<void> showMenteeRequest(
  BuildContext context,
  AppointmentRepository repository,
  String id,
) async {
  final refresh = StreamController<void>.broadcast();
  final detail = repository.watchDetail(id, refresh: refresh.stream);
  AppointmentStatus? outcome;
  try {
    outcome = await showRequestSheet<AppointmentStatus>(
      context,
      (sheet) => SafeArea(
        top: false,
        child: StreamBuilder<AppointmentDetail?>(
          stream: detail,
          builder: (context, snapshot) {
            final Widget content;
            if (snapshot.hasError) {
              content = Padding(
                key: const ValueKey('mentee-error'),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                child: RequestSheetMessage(
                  title: 'Couldn’t load this request',
                  message: 'Check your connection and try again.',
                  primaryLabel: 'Try again',
                  onPrimary: () => refresh.add(null),
                  secondaryLabel: 'Back to home',
                  onSecondary: () => Navigator.pop(sheet),
                ),
              );
            } else if (snapshot.connectionState == ConnectionState.waiting) {
              content = Padding(
                key: const ValueKey('mentee-loading'),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RequestSheetSkeleton(showAvatar: false),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(sheet),
                      child: const Text('Back to home'),
                    ),
                  ],
                ),
              );
            } else {
              final room = snapshot.data;
              if (room == null || room.status == AppointmentStatus.cancelled) {
                content = Padding(
                  key: ValueKey(
                    room == null ? 'mentee-unavailable' : 'mentee-cancelled',
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  child: RequestSheetMessage(
                    title: room == null
                        ? 'Request unavailable'
                        : 'Request cancelled',
                    message: room == null
                        ? 'This request is no longer available.'
                        : 'This request has been cancelled and moved to History.',
                    secondaryLabel: 'Back to home',
                    onSecondary: () => Navigator.pop(sheet),
                  ),
                );
              } else if (room.status != AppointmentStatus.pending) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (sheet.mounted &&
                      ModalRoute.of(sheet)?.isCurrent == true) {
                    Navigator.pop(sheet, room.status);
                  }
                });
                content = const Padding(
                  key: ValueKey('mentee-entering'),
                  padding: EdgeInsets.all(24),
                  child: Center(heightFactor: 1, child: ClinicLoader()),
                );
              } else {
                content = RequestSentPage(
                  key: ValueKey('mentee-pending-${room.id}'),
                  asSheet: true,
                  repository: repository,
                  room: room,
                  topic: room.customTopic ?? room.topic,
                  target: 'Open to any mentor',
                  loadTargetName: room.targetMentorId == null
                      ? null
                      : () => repository.loadMentorName(room.targetMentorId!),
                  scheduled: room.scheduledAt?.toLocal(),
                  cancel: () => repository.cancel(id),
                );
              }
            }
            return ClinicReveal(animateSize: true, child: content);
          },
        ),
      ),
    );
  } finally {
    await refresh.close();
  }
  if (outcome != null && context.mounted) {
    if (outcome == AppointmentStatus.accepted ||
        outcome == AppointmentStatus.inProgress) {
      showClinicToast(
        context,
        "Your mentor confirmed the request.",
        kind: ToastKind.success,
      );
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SessionRoomPage(repository, id)),
    );
  }
}

class SessionRoomPage extends StatefulWidget {
  const SessionRoomPage(
    this.repository,
    this.id, {
    super.key,
    this.waitingTarget,
    this.initialRoom,
  });
  final AppointmentSummary? initialRoom;
  final String? waitingTarget;
  final AppointmentRepository repository;
  final String id;
  @override
  State<SessionRoomPage> createState() => _SessionRoomPageState();
}

class _SessionRoomPageState extends State<SessionRoomPage>
    with WidgetsBindingObserver {
  final refresh = StreamController<void>.broadcast();
  late final room = widget.repository.watchDetail(
    widget.id,
    refresh: refresh.stream,
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh.add(null);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    refresh.close();
    super.dispose();
  }

  final notesDraft = SessionNotesDraft();
  late bool waitingForMentor = widget.waitingTarget != null;
  bool ending = false;
  Future<void> endSession(AppointmentDetail r) async {
    if (ending) return;
    ending = true;
    try {
      final repo = widget.repository;
      var announced = false;
      try {
        await repo.client.rpc(
          'set_session_notes_started',
          params: {'room_id': r.id, 'editing': true},
        );
        announced = true;
      } on PostgrestException catch (error) {
        // Older deployments support finalization without a notes activity signal.
        if (error.code != 'PGRST202') rethrow;
      }
      if (!mounted) return;
      final finished = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => CompleteSessionPage(repo, r, draft: notesDraft),
        ),
      );
      if (finished != true && announced) {
        await repo.client.rpc(
          'set_session_notes_started',
          params: {'room_id': r.id, 'editing': false},
        );
      } else if (finished == true && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SessionHistoryPage(
              repo,
              r.id,
              r.customTopic ?? r.topic,
              mentor: true,
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        showClinicToast(
          context,
          'Could not update the room. Please try again.',
        );
      }
    } finally {
      ending = false;
    }
  }

  bool busy = false;
  Future<void> ready(bool undo) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (undo) {
        await widget.repository.unready(widget.id);
      } else {
        await widget.repository.ready(widget.id);
      }
    } catch (_) {
      if (mounted) {
        showClinicToast(
          context,
          'Could not update readiness. Check the room and try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          refresh.add(null);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AppointmentDetail?>(
    stream: room,
    builder: (context, snapshot) {
      final isSessionLog =
          snapshot.data?.status == AppointmentStatus.completed ||
          snapshot.data?.status == AppointmentStatus.cancelled;
      return ClinicBackdrop(
        footerDots: isSessionLog,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            toolbarHeight: 48,
            centerTitle: isSessionLog,
            title: isSessionLog ? const Text('Session Log') : null,
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: ClinicBrandMark(size: 32),
              ),
            ],
          ),
          body: SafeArea(
          child: Builder(
          builder: (context) {
            if (snapshot.hasError) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: RequestSheetMessage(
                      title: 'Couldn’t load this room',
                      message: 'Check your connection and try again.',
                      primaryLabel: 'Try again',
                      onPrimary: () => refresh.add(null),
                      secondaryLabel: 'Back',
                      onSecondary: () => Navigator.maybePop(context),
                    ),
                  ),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              final initial = widget.initialRoom;
              if (initial != null &&
                  initial.id == widget.id &&
                  initial.status == AppointmentStatus.inProgress &&
                  initial.startedAt != null) {
                return SessionClock(
                  start: initial.startedAt,
                  serverTime: widget.repository.serverTime,
                  topic: initial.topic,
                  notesStarted: false,
                );
              }
              return const Padding(
                padding: EdgeInsets.all(20),
                child: FeedSkeleton(),
              );
            }
            final r = snapshot.data;
            if (r == null) {
              return const Center(
                child: Text('This room is no longer available.'),
              );
            }
            final primary = r.mentors.where((m) => m.isPrimary).firstOrNull;
            final viewer = widget.repository.client.auth.currentUser?.id;
            if (viewer == r.menteeId && r.status == AppointmentStatus.pending) {
              waitingForMentor = true;
            }
            if (waitingForMentor &&
                (r.status == AppointmentStatus.accepted ||
                    r.status == AppointmentStatus.inProgress)) {
              waitingForMentor = false;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && ModalRoute.of(context)?.isCurrent == true) {
                  showClinicToast(
                    context,
                    'Your mentor confirmed the request.',
                    kind: ToastKind.success,
                  );
                }
              });
            }
            if ((r.status == AppointmentStatus.pending &&
                    viewer == r.menteeId) ||
                r.status == AppointmentStatus.cancelled) {
              return RequestSentPage(
                key: ValueKey((r.id, r.targetMentorId)),
                repository: widget.repository,
                room: r,
                topic: r.customTopic ?? r.topic,
                target: widget.waitingTarget ?? 'Open to any mentor',
                loadTargetName:
                    r.targetMentorId == null || widget.waitingTarget != null
                    ? null
                    : () => widget.repository.loadMentorName(r.targetMentorId!),
                scheduled: r.scheduledAt?.toLocal(),
                cancel: () => widget.repository.cancel(r.id),
              );
            }
            if (r.status == AppointmentStatus.inProgress) {
              final clock = SessionClock(
                start: r.startedAt,
                serverTime: widget.repository.serverTime,
                topic: r.customTopic ?? r.topic,
                notesStarted: r.notesStarted,
                onEnd: r.canFinalize ? () => endSession(r) : null,
              );
              if (widget.initialRoom?.status == AppointmentStatus.inProgress) {
                return clock;
              }
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 280,
                ),
                builder: (_, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - value)),
                    child: child,
                  ),
                ),
                child: clock,
              );
            }
            if (r.status == AppointmentStatus.completed) {
              return SessionHistoryPage(
                widget.repository,
                r.id,
                r.customTopic ?? r.topic,
                mentor: viewer != r.menteeId,
                embedded: true,
              );
            }
            final undo =
                r.status == AppointmentStatus.accepted &&
                ((viewer == r.menteeId && r.menteeReady) ||
                    (primary != null && viewer == primary.id && r.mentorReady));
            return RequestReveal(
              key: ValueKey((r.id, r.status)),
              child: HandoffLayout(
                status: r.status == AppointmentStatus.accepted
                    ? 'Mentor confirmed'
                    : r.status.name,
                topic: r.customTopic ?? r.topic,
                star: r.isStar == true,
                actions: [
                  if (undo)
                    OutlinedButton(
                      onPressed: busy ? null : () => ready(true),
                      child: Text(busy ? 'Updating…' : 'Mark unready'),
                    )
                  else if (r.canReady)
                    FilledButton(
                      onPressed: busy ? null : () => ready(false),
                      child: Text(busy ? 'Updating…' : 'Mark ready'),
                    ),
                ],
                children: [
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Request details'),
                    children: [
                      HandoffRow(
                        'When',
                        Text(
                          r.scheduledAt == null
                              ? 'ASAP'
                              : '${MaterialLocalizations.of(context).formatMediumDate(r.scheduledAt!.toLocal())} · ${TimeOfDay.fromDateTime(r.scheduledAt!.toLocal()).format(context)}',
                        ),
                      ),
                      if (r.courseCode case final String code
                          when code.isNotEmpty)
                        HandoffRow('Course', Text(code)),
                      if (r.professorName case final String name
                          when name.isNotEmpty)
                        HandoffRow('Professor', Text(name)),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Participants · ${[r.menteeReady, r.mentorReady].where((ready) => ready).length} of 2 ready',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  for (final entry in [
                    (
                      r.menteeName.trim().isEmpty ? 'Mentee' : r.menteeName,
                      r.menteeReady,
                      r.menteeId,
                      false,
                    ),
                    (
                      (primary?.name.trim().isEmpty ?? true)
                          ? 'Mentor'
                          : primary!.name,
                      r.mentorReady,
                      primary?.id,
                      true,
                    ),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ParticipantAvatar(
                        repository: widget.repository,
                        id: entry.$3,
                        name: entry.$1,
                      ),
                      title: Text(entry.$1),
                      subtitle: Text(
                        '${entry.$4 ? 'Mentor' : 'Mentee'}${entry.$3 == viewer ? ' · You' : ''}',
                      ),
                      onTap: entry.$3 == null
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ParticipantProfilePage(
                                  entry.$3!,
                                  mentor: entry.$4,
                                ),
                              ),
                            ),
                      trailing: r.status == AppointmentStatus.accepted
                          ? Builder(
                              builder: (context) {
                                final c = ClinicColors.of(context);
                                final readyColor = entry.$2
                                    ? c.successBg
                                    : (c.isDark
                                          ? c.surfaceElevated
                                          : const Color(0xffe4e3e5));
                                final readyInk = entry.$2
                                    ? c.successInk
                                    : (c.isDark
                                          ? c.inkMuted
                                          : const Color(0xff57545a));
                                return AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: Chip(
                                    key: ValueKey(entry.$2),
                                    side: BorderSide.none,
                                    backgroundColor: readyColor,
                                    avatar: Icon(
                                      entry.$2
                                          ? Icons.check_circle_outline
                                          : Icons.schedule,
                                      size: 16,
                                      color: readyInk,
                                    ),
                                    label: Text(
                                      entry.$2 ? 'Ready' : 'Not ready',
                                      style: TextStyle(color: readyInk),
                                    ),
                                  ),
                                );
                              },
                            )
                          : const Icon(Icons.chevron_right),
                    ),
                ],
              ),
            );
          },
        ),
      ),
        ),
      );
    },
  );
}
