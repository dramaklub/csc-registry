import 'dart:math' as math;

import 'package:flutter/material.dart';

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
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0xF2EEE7F5), Color(0x00EEE7F5)],
                      stops: [0.0, 0.78],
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
                  ),
                ),
              ),
              Container(
                width: medallionSize,
                height: medallionSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFEBE5F2)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x10242326),
                      blurRadius: 10,
                      offset: Offset(0, 3),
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
  const _ClinicOrbitPainter({required this.turns, required this.strokeWidth});

  final double turns;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth * 2) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = const Color(0xFFEAE2F3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final angle = turns * 2 * math.pi - math.pi / 2;

    final purplePaint = Paint()
      ..color = const Color(0xFF5B3F91)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, angle, math.pi * 0.52, false, purplePaint);

    final yellowPaint = Paint()
      ..color = const Color(0xFFFFDE59)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 0.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      angle + math.pi * 0.88,
      math.pi * 0.28,
      false,
      yellowPaint,
    );
  }

  @override
  bool shouldRepaint(_ClinicOrbitPainter oldDelegate) =>
      oldDelegate.turns != turns || oldDelegate.strokeWidth != strokeWidth;
}

class FeedSkeleton extends StatelessWidget {
  const FeedSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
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
                  color: const Color(0xFFEEE9F2),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          const LinearProgressIndicator(minHeight: 2),
        ],
      ),
    ),
  );
}
