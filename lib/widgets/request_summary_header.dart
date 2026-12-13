import 'package:flutter/material.dart';

import 'clinic_theme.dart';

class RequestSummaryHeader extends StatelessWidget {
  const RequestSummaryHeader(this.title, this.count, {super.key});
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Material(
      color: Colors.transparent,
      elevation: 0,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.divider)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 36,
                      height: 1.12,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    count.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 56,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      color: c.countColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
