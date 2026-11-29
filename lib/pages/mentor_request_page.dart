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

class MentorRequestPage extends StatefulWidget {
  const MentorRequestPage(this.repository, this.item, {super.key});
  final AppointmentRepository repository;
  final AppointmentSummary item;
  @override
  State<MentorRequestPage> createState() => _MentorRequestPageState();
}

class _MentorRequestPageState extends State<MentorRequestPage> {
  late Future<AppointmentDetail?> detail = widget.repository.loadDetail(
    widget.item.id,
  );
  bool busy = false;
  Future<void> claim() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.repository.claim(widget.item.id);
      if (mounted) {
        showClinicToast(
          context,
          'Mentorship confirmed.',
          kind: ToastKind.success,
        );
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          detail = widget.repository.loadDetail(widget.item.id);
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
    child: Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(centerTitle: true, title: const Text('Request details')),
      body: SafeArea(
        child: FutureBuilder<AppointmentDetail?>(
          future: detail,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: ClinicLoader());
            }
            if (snap.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(
                    () => detail = widget.repository.loadDetail(widget.item.id),
                  ),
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
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEE7F5),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (room.isStar == true)
                        const Chip(
                          label: Text('STAR'),
                          backgroundColor: Color(0xFFF8D664),
                          side: BorderSide.none,
                        ),
                      Text(
                        room.customTopic ?? room.topic,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      if (room.menteeName.trim().isNotEmpty)
                        Text(
                          room.menteeName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Text(clinicTime(context, room.scheduledAt)),
                      const SizedBox(height: 24),
                      for (final row in {
                        'Course code': room.courseCode,
                        'Professor': room.professorName,
                        'Date requested': clinicTime(
                          context,
                          widget.item.createdAt,
                        ),
                      }.entries)
                        if (row.value?.isNotEmpty == true)
                          Column(
                            children: [
                              const Divider(
                                height: 1,
                                color: Color(0xFFD9D2DF),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        row.key,
                                        style: const TextStyle(
                                          color: Color(0xFF615A67),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Text(
                                        row.value!,
                                        textAlign: TextAlign.end,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                    ],
                  ),
                ),
                if (room.canClaim) ...[
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: busy ? null : claim,
                    child: Text(busy ? 'Confirming…' : 'Confirm mentorship'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
}
