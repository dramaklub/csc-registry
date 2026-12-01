import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';

import 'request_sent_page.dart';
import 'participant_profile_page.dart';

import 'session_history_page.dart';
import 'complete_session_page.dart';

import 'package:flutter/material.dart';

import '../appointment_detail.dart';
import '../appointment_feed.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_feedback.dart';
import '../widgets/clinic_loader.dart';

class SessionRoomPage extends StatefulWidget {
  const SessionRoomPage(this.repository, this.id, {super.key});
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
          if ((r.status == AppointmentStatus.pending && viewer == r.menteeId) ||
              r.status == AppointmentStatus.cancelled) {
            return RequestSentPage(
              embedded: true,
              room: r,
              topic: r.customTopic ?? r.topic,
              target: r.targetMentorId == null
                  ? 'Open to any mentor'
                  : 'Selected mentor',
              scheduled: r.scheduledAt?.toLocal(),
              cancel: () => widget.repository.cancel(r.id),
            );
          }
          final undo =
              r.status == AppointmentStatus.accepted &&
              ((viewer == r.menteeId && r.menteeReady) ||
                  (primary != null && viewer == primary.id && r.mentorReady));
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                color: const Color(0xFFEEE7F5),
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(24),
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
              Card(
                color: const Color(0xFFF0ECF4),
                elevation: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Text(
                        'Participants',
                        style: TextStyle(fontWeight: FontWeight.bold),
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
                                child: Text(
                                  entry.$2 ? 'Ready' : 'Not ready',
                                  key: ValueKey(entry.$2),
                                ),
                              )
                            : const Icon(Icons.chevron_right),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (r.canFinalize)
                FilledButton(
                  onPressed: () async {
                    final repository = widget.repository;
                    final finished = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CompleteSessionPage(widget.repository, r),
                      ),
                    );
                    if (finished == true && context.mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SessionHistoryPage(
                            repository,
                            r.id,
                            r.customTopic ?? r.topic,
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('End session'),
                ),
              if (r.status == AppointmentStatus.completed)
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SessionHistoryPage(
                        widget.repository,
                        r.id,
                        r.customTopic ?? r.topic,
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
          );
        },
      ),
    ),
  );
}
