import 'session_row_trailing.dart';

import 'package:flutter/material.dart';

import '../appointment_feed.dart';

class ConfirmedSessionRow extends StatelessWidget {
  const ConfirmedSessionRow(
    this.item, {
    super.key,
    required this.mentor,
    required this.when,
    this.onTap,
  });
  final AppointmentSummary item;
  final bool mentor;
  final String when;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final name = mentor ? item.menteeName : item.mentorName;
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onTap,
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xffeee7f5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.school_outlined, color: Color(0xff5b3f91)),
          ),
          title: Text(
            item.topic,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  if (name != null && name.trim().isNotEmpty) name,
                  when,
                ].join(' · '),
              ),
              Text(
                item.status == AppointmentStatus.inProgress
                    ? 'Session in progress'
                    : mentor
                    ? '✓ Request claimed'
                    : '✓ Mentor confirmed',
                style: const TextStyle(color: Color(0xff216344)),
              ),
            ],
          ),
          trailing: SessionRowTrailing(star: item.isStar == true),
        ),
        const Divider(height: 16, thickness: 1, color: Color(0xffe6e1ea)),
      ],
    );
  }
}
