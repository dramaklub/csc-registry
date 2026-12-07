import '../widgets/request_reveal.dart';
import '../widgets/session_clock.dart';

import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';

import 'request_sent_page.dart';
import 'participant_profile_page.dart';

import 'session_history_page.dart';
import 'complete_session_page.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../appointment_detail.dart';
import '../appointment_feed.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';

class SessionRoomPage extends StatefulWidget {
  const SessionRoomPage(
    this.repository,
    this.id, {
    super.key,
    this.waitingTarget,
  });
  final String? waitingTarget;
  final AppointmentRepository repository;
  final String id;
  @override
  State<SessionRoomPage> createState() => _SessionRoomPageState();
}

class _SessionRoomPageState extends State<SessionRoomPage> {
  final refresh = StreamController<void>.broadcast();
  late final room = widget.repository.watchDetail(
    widget.id,
    refresh: refresh.stream,
  );
  @override
  void dispose() {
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF9F6),
    appBar: AppBar(
      backgroundColor: const Color(0xFFFAF9F6),
      title: const Text('Session room'),
      centerTitle: false,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: SvgPicture.asset(
            'assets/mentee_home/brand.svg',
            width: 32,
            height: 32,
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: StreamBuilder<AppointmentDetail?>(
        stream: room,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => refresh.add(null),
                child: const Text('Unable to load room · Retry'),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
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
            if (widget.waitingTarget != null) {
              return RequestSentPage(
                embedded: true,
                topic: r.customTopic ?? r.topic,
                target: widget.waitingTarget!,
                scheduled: r.scheduledAt?.toLocal(),
                cancel: () => widget.repository.cancel(r.id),
              );
            }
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
          if ((r.status == AppointmentStatus.pending && viewer == r.menteeId) ||
              r.status == AppointmentStatus.cancelled) {
            return RequestSentPage(
              key: ValueKey((r.id, r.targetMentorId)),
              embedded: true,
              room: r,
              topic: r.customTopic ?? r.topic,
              target: 'Open to any mentor',
              loadTargetName: r.targetMentorId == null
                  ? null
                  : () => widget.repository.loadMentorName(r.targetMentorId!),
              scheduled: r.scheduledAt?.toLocal(),
              cancel: () => widget.repository.cancel(r.id),
            );
          }
          if (r.status == AppointmentStatus.inProgress) {
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 280,
              ),
              builder: (_, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - value)),
                  child: child,
                ),
              ),
              child: SessionClock(
                start: r.startedAt,
                topic: r.customTopic ?? r.topic,
                notesStarted: r.notesStarted,
                onEnd: r.canFinalize ? () => endSession(r) : null,
              ),
            );
          }
          final undo =
              r.status == AppointmentStatus.accepted &&
              ((viewer == r.menteeId && r.menteeReady) ||
                  (primary != null && viewer == primary.id && r.mentorReady));
          return RequestReveal(
            key: ValueKey((r.id, r.status)),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Padding(
                  padding: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          switch (r.status) {
                            AppointmentStatus.inProgress => 'In progress',
                            AppointmentStatus.accepted =>
                              'Waiting for participants',
                            AppointmentStatus.completed => 'Completed',
                            AppointmentStatus.cancelled => 'Cancelled',
                            AppointmentStatus.pending => 'Pending',
                          },
                          style: const TextStyle(
                            color: Color(0xFF5B3F91),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          r.customTopic ?? r.topic,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(),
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
                          title: Text(entry.$1),
                          subtitle: Text(entry.$4 ? 'Mentor' : 'Mentee'),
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
                              ? AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: Chip(
                                    key: ValueKey(entry.$2),
                                    side: BorderSide.none,
                                    backgroundColor: entry.$2
                                        ? const Color(0xffceeddb)
                                        : const Color(0xffe4e3e5),
                                    avatar: Icon(
                                      entry.$2
                                          ? Icons.check_circle_outline
                                          : Icons.schedule,
                                      size: 16,
                                      color: entry.$2
                                          ? const Color(0xff225d3a)
                                          : const Color(0xff57545a),
                                    ),
                                    label: Text(
                                      entry.$2 ? 'Ready' : 'Not ready',
                                    ),
                                  ),
                                )
                              : const Icon(Icons.chevron_right),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (r.status == AppointmentStatus.completed)
                  FilledButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SessionHistoryPage(
                          widget.repository,
                          r.id,
                          r.customTopic ?? r.topic,
                          mentor: viewer != r.menteeId,
                        ),
                      ),
                    ),
                    child: const Text('View session history'),
                  ),
                if (r.canReady || undo) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : () => ready(undo),
                    child: Text(
                      busy
                          ? 'Updating…'
                          : undo
                          ? 'Mark unready'
                          : 'Mark ready',
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}
