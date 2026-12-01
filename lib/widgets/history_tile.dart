import 'package:flutter/material.dart';

import '../appointment_feed.dart';

class HistoryTile extends StatelessWidget {
  const HistoryTile(this.item, {super.key, this.onTap, this.mentor = false});
  final AppointmentSummary item;
  final VoidCallback? onTap;
  final bool mentor;
  @override
  Widget build(BuildContext context) {
    final date = (item.scheduledAt ?? item.createdAt).toLocal();
    final cancelled = item.status == AppointmentStatus.cancelled;
    final ink = cancelled ? const Color(0xffa83e50) : const Color(0xff29262c);
    final month = const [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ][date.month - 1];
    return Card(
      color: const Color(0xffefeeeb),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xffe3e2df),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      date.day.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                    Text(month, style: TextStyle(fontSize: 11, color: ink)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.topic,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(mentor ? item.menteeName : item.mentorName ?? ''),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 90,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (item.isStar == true)
                      const Chip(
                        label: Text('STAR'),
                        backgroundColor: Color(0xffffdf78),
                        side: BorderSide.none,
                      ),
                    Text(
                      cancelled ? 'Cancelled' : '✓ Completed',
                      style: TextStyle(color: ink, fontSize: 12),
                    ),
                    if (!cancelled)
                      Text(
                        item.feedbackSubmitted
                            ? 'Feedback received'
                            : 'Pending feedback',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyHistory extends StatelessWidget {
  const EmptyHistory({super.key});
  @override
  Widget build(BuildContext context) => const Card(
    elevation: 0,
    color: Color(0xffefeeeb),
    child: Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.history, color: Color(0xff5b3f91)),
          SizedBox(height: 12),
          Text(
            'No past sessions.',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text('Completed sessions and cancelled requests will appear here.'),
        ],
      ),
    ),
  );
}
