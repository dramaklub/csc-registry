import 'package:flutter/material.dart';

class SessionRowTrailing extends StatelessWidget {
  const SessionRowTrailing({super.key, required this.star});

  final bool star;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (star) ...[
        DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xfff8d664),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              '★ STAR',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xff493600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
      const Icon(Icons.chevron_right),
    ],
  );
}
