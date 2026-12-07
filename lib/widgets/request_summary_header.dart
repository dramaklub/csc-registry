import 'package:flutter/material.dart';

class RequestSummaryHeader extends StatelessWidget {
  const RequestSummaryHeader(this.title, this.count, {super.key});
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    elevation: 0,
    shadowColor: const Color(0x24503B69),
    borderRadius: BorderRadius.circular(18),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 16),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE1DAE8))),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 36,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF29252E),
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 12),
                Text(
                  count.toString().padLeft(2, '0'),
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 56,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFBCAAD5),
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
