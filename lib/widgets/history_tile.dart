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
    final ink = cancelled ? const Color(0xffa83e50) : const Color(0xff216344);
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
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 48,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: cancelled
                          ? const Color(0xfff9dfe0)
                          : const Color(0xffdaefdf),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          date.day.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 22,
                            height: 1,
                            fontWeight: FontWeight.bold,
                            color: ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          month,
                          style: TextStyle(fontSize: 11, height: 1, color: ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.topic,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 17,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (person != null && person.trim().isNotEmpty)
                          Text(person),
                        Text(
                          cancelled ? 'Cancelled' : 'Completed',
                          style: TextStyle(color: ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Center(child: SessionRowTrailing(star: item.isStar == true)),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, color: Color(0xffe6e1ea)),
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
