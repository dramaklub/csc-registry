import 'session_row_trailing.dart';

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
    final person = mentor ? item.menteeName : item.mentorName;
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onTap,
          leading: Container(
            width: 48,
            decoration: BoxDecoration(
              color: const Color(0xffefecf4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  date.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
                Text(month, style: TextStyle(fontSize: 11, color: ink)),
              ],
            ),
          ),
          title: Text(
            item.topic,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (person != null && person.trim().isNotEmpty) Text(person),
              Text(
                cancelled ? 'Cancelled' : '✓ Completed',
                style: TextStyle(
                  color: cancelled ? ink : const Color(0xff216344),
                ),
              ),
              if (!cancelled)
                Text(
                  item.feedbackSubmitted
                      ? 'Feedback received'
                      : 'Pending feedback',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          trailing: SessionRowTrailing(star: item.isStar == true),
        ),
        const Divider(height: 24, color: Color(0xffe6e1ea)),
      ],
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
