import 'package:flutter/material.dart';

class SessionOutcomeBanner extends StatelessWidget {
  const SessionOutcomeBanner({super.key, required this.cancelled});

  final bool cancelled;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    decoration: BoxDecoration(
      color: cancelled ? const Color(0xfff9dfe0) : const Color(0xffdaefdf),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      cancelled ? 'Cancelled' : 'Session Completed',
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: cancelled ? const Color(0xff812d40) : const Color(0xff216344),
      ),
    ),
  );
}
