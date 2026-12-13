import 'package:flutter/material.dart';

import 'clinic_theme.dart';

class SessionOutcomeBanner extends StatelessWidget {
  const SessionOutcomeBanner({super.key, required this.cancelled});

  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Container(
      width: double.infinity,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: cancelled ? c.dangerBg : c.successBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        cancelled ? 'Cancelled' : 'Session Completed',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: cancelled ? c.dangerInk : c.successInk,
        ),
      ),
    );
  }
}
