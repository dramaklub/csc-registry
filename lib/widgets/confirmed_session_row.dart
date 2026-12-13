import 'package:flutter/material.dart';

import '../appointment_feed.dart';
import 'clinic_theme.dart';

class ConfirmedSessionRow extends StatefulWidget {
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
  State<ConfirmedSessionRow> createState() => _ConfirmedSessionRowState();
}

class _ConfirmedSessionRowState extends State<ConfirmedSessionRow>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      pulse.stop();
      pulse.value = 0;
    } else if (!pulse.isAnimating) {
      pulse.repeat();
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final item = widget.item;
    final name = widget.mentor ? item.menteeName : item.mentorName;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RoomPulse(pulse),
          child: Material(
            color: c.isDark ? c.activeRoomBg : const Color(0xff53179c),
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              child: Container(
                decoration: c.isDark
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0x66FFDE59),
                          width: 1.2,
                        ),
                      )
                    : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.isDark
                                ? c.activeRoomBadgeBg
                                : const Color(0xffffefac),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            child: Text(
                              item.status == AppointmentStatus.inProgress
                                  ? 'Session in progress'
                                  : 'Mentor confirmed',
                              style: TextStyle(
                                color: c.isDark
                                    ? c.activeRoomBadgeInk
                                    : const Color(0xff493600),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        if (item.isStar == true)
                          const Text(
                            '★ STAR',
                            style: TextStyle(
                              color: Color(0xffffde59),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.topic,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: c.activeRoomInk,
                      ),
                    ),
                    Text(
                      [
                        if (name != null && name.trim().isNotEmpty) name,
                        widget.when,
                      ].join(' · '),
                      style: TextStyle(
                        color: c.isDark ? c.inkMuted : const Color(0xfff1e2ff),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoomPulse extends CustomPainter {
  _RoomPulse(this.animation) : super(repaint: animation);
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final row = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(20),
    );
    for (final delay in [0.0, 0.09]) {
      final progress = (animation.value - delay) / 0.24;
      if (progress <= 0 || progress >= 1) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xffffde59)
            .withValues(alpha: 1 - progress * progress);
      canvas.drawRRect(row.inflate(8 * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_RoomPulse oldDelegate) =>
      animation != oldDelegate.animation;
}
