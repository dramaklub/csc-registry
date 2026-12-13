import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'clinic_theme.dart';

class ClinicLoader extends StatefulWidget {
  const ClinicLoader({super.key, this.size = 64, this.showHalo = false});

  final double size;
  final bool showHalo;

  @override
  State<ClinicLoader> createState() => _ClinicLoaderState();
}

class _ClinicLoaderState extends State<ClinicLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final size = widget.size;
    final medallionSize = size * 0.64;
    final strokeWidth = size >= 90 ? 3.5 : 3.0;
    return Semantics(
      label: 'Loading The Registry',
      liveRegion: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.showHalo)
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        c.loaderHalo,
                        c.loaderHalo.withValues(alpha: 0),
                      ],
                      stops: const [0.0, 0.78],
                    ),
                  ),
                ),
              AnimatedBuilder(
                animation: _controller,
                builder: (_, _) => CustomPaint(
                  size: Size.square(size),
                  painter: _ClinicOrbitPainter(
                    turns: _controller.value,
                    strokeWidth: strokeWidth,
                    trackColor: c.loaderTrack,
                    arc1Color: c.loaderArc1,
                    arc2Color: c.loaderArc2,
                  ),
                ),
              ),
              Container(
                width: medallionSize,
                height: medallionSize,
                decoration: BoxDecoration(
                  color: c.loaderMedallion,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.loaderMedallionBorder),
                  boxShadow: [
                    BoxShadow(
                      color: c.isDark
                          ? const Color(0x33000000)
                          : const Color(0x10242326),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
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

class _ClinicOrbitPainter extends CustomPainter {
  const _ClinicOrbitPainter({
    required this.turns,
    required this.strokeWidth,
    required this.trackColor,
    required this.arc1Color,
    required this.arc2Color,
  });

  final double turns;
  final double strokeWidth;
  final Color trackColor;
  final Color arc1Color;
  final Color arc2Color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth * 2) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final angle = turns * 2 * math.pi - math.pi / 2;

    final primaryPaint = Paint()
      ..color = arc1Color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, angle, math.pi * 0.52, false, primaryPaint);

    final secondaryPaint = Paint()
      ..color = arc2Color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 0.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      angle + math.pi * 0.88,
      math.pi * 0.28,
      false,
      secondaryPaint,
    );
  }

  @override
  bool shouldRepaint(_ClinicOrbitPainter oldDelegate) =>
      oldDelegate.turns != turns ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.arc1Color != arc1Color ||
      oldDelegate.arc2Color != arc2Color;
}

class FeedSkeleton extends StatelessWidget {
  const FeedSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Semantics(
      label: 'Loading requests',
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final height in [60.0, 80.0, 80.0])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: c.skeletonBone,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: c.loaderTrack,
              color: c.accent,
            ),
          ],
        ),
      ),
    );
  }
}
