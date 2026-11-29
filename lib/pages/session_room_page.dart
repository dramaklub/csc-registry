import 'mentor_qr_page.dart';
import 'scan_session_page.dart';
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
  Stream<AppointmentDetail?> watch() async* {
    yield await widget.repository.loadDetail(widget.id);
    yield* Stream.periodic(
      const Duration(seconds: 4),
      (_) => widget.id,
    ).asyncMap(widget.repository.loadDetail);
  }

  late Stream<AppointmentDetail?> room = watch();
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
          room = watch();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Session room'), centerTitle: true),
    body: SafeArea(
      child: StreamBuilder<AppointmentDetail?>(
        stream: room,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => room = watch()),
                child: const Text('Unable to load room · Retry'),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: ClinicLoader());
          }
          final r = snapshot.data;
          if (r == null) {
            return const Center(
              child: Text('This room is no longer available.'),
            );
          }
          final primary = r.mentors.where((m) => m.isPrimary).firstOrNull;
          final viewer = widget.repository.client.auth.currentUser?.id;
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
                  child: Text(
                    r.customTopic ?? r.topic,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ),
              for (final entry in [
                (
                  r.menteeName.trim().isEmpty ? 'Mentee' : r.menteeName,
                  r.menteeReady,
                ),
                (
                  (primary?.name.trim().isEmpty ?? true)
                      ? 'Mentor'
                      : primary!.name,
                  r.mentorReady,
                ),
              ])
                ListTile(
                  title: Text(entry.$1),
                  trailing: Text(entry.$2 ? 'Ready' : 'Not ready'),
                ),
              const Divider(),
              Text(switch (r.status) {
                AppointmentStatus.accepted => 'Waiting for both participants',
                AppointmentStatus.inProgress => 'Session in progress',
                AppointmentStatus.completed => 'Session completed',
                AppointmentStatus.cancelled => 'Session cancelled',
                AppointmentStatus.pending => 'Awaiting a mentor',
              }, textAlign: TextAlign.center),
              if (r.canFinalize)
                FilledButton(
                  onPressed: () async {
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
                            widget.repository,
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
              if (r.status == AppointmentStatus.accepted &&
                  primary != null &&
                  primary.id == viewer)
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MentorQrPage(widget.repository, r.id),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code),
                  label: const Text('Show check-in code'),
                ),
              if (r.status == AppointmentStatus.accepted &&
                  r.menteeId == viewer &&
                  !r.menteeReady)
                OutlinedButton.icon(
                  onPressed: () async {
                    final status = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ScanSessionPage(widget.repository, r.id),
                      ),
                    );
                    if (!context.mounted || status == null) return;
                    showClinicToast(
                      context,
                      status == 'in_progress'
                          ? 'Session started.'
                          : 'Checked in. Waiting for the mentor.',
                      kind: ToastKind.success,
                    );
                    setState(() => room = watch());
                  },
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan mentor code'),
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
