import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'clinic_theme.dart';

/// Two-tier Registry backdrop adapted to both Light (warm paper + lilac) and
/// Dark Direction A (brand charcoal #22232A/#30313A + gold #FFDE59).
class ClinicBackdrop extends StatefulWidget {
  const ClinicBackdrop({
    super.key,
    required this.child,
    this.enabled = true,
    this.footerDots = true,
  });

  final Widget child;
  final bool enabled;
  final bool footerDots;

  @override
  State<ClinicBackdrop> createState() => _ClinicBackdropState();
}

class _ClinicBackdropState extends State<ClinicBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.footerDots ? 1.0 : 0.0,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 380),
  );

  @override
  void didUpdateWidget(covariant ClinicBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.footerDots != widget.footerDots) {
      final reduced = MediaQuery.disableAnimationsOf(context);
      if (reduced) {
        _controller.value = widget.footerDots ? 1.0 : 0.0;
      } else if (widget.footerDots) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final c = ClinicColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _PaperGrainPainter(c),
                  isComplex: true,
                  willChange: false,
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (_, child) => Opacity(
                  opacity: (1.0 - _controller.value).clamp(0.0, 1.0),
                  child: child,
                ),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _SubtleWarmthPainter(c),
                    isComplex: true,
                    willChange: false,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, child) {
                    final t = _controller.value;
                    if (t <= 0.001) return const SizedBox.shrink();
                    final slideT = Curves.easeInOutCubic.transform(t);
                    final opacityT = Curves.easeOut.transform(t);
                    return FractionalTranslation(
                      translation: Offset(0, (1.0 - slideT) * 0.42),
                      child: Opacity(opacity: opacityT, child: child),
                    );
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _FooterDotMatrixPainter(c),
                      isComplex: true,
                      willChange: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _PaperGrainPainter extends CustomPainter {
  const _PaperGrainPainter(this.colors);

  final ClinicColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.drawRect(Offset.zero & size, Paint()..color = colors.canvas);

    const cell = 14.0;
    final cols = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    final total = cols * rows;
    if (total <= 0) return;

    final darkPoints = Float32List(total * 2);
    final lightPoints = Float32List(total * 2);
    var darkCount = 0;
    var lightCount = 0;

    var seed = 0x51C39A2B;
    int nextRand() {
      seed ^= (seed << 13) & 0x7fffffff;
      seed ^= (seed >> 17);
      seed ^= (seed << 5) & 0x7fffffff;
      return seed;
    }

    for (var row = 0; row < rows; row++) {
      final baseY = row * cell;
      for (var col = 0; col < cols; col++) {
        final baseX = col * cell;
        final rx = (nextRand() & 0xFF) / 255.0;
        final ry = (nextRand() & 0xFF) / 255.0;
        final x = baseX + rx * cell;
        final y = baseY + ry * cell;
        if (x > size.width || y > size.height) continue;

        final tone = nextRand() & 3;
        if (tone == 0) {
          darkPoints[darkCount++] = x;
          darkPoints[darkCount++] = y;
        } else if (tone == 1) {
          lightPoints[lightCount++] = x;
          lightPoints[lightCount++] = y;
        }
      }
    }

    if (darkCount > 0) {
      final darkPaint = Paint()
        ..color = colors.backdropGrainPrimary
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.sublistView(darkPoints, 0, darkCount),
        darkPaint,
      );
    }

    if (lightCount > 0) {
      final lightPaint = Paint()
        ..color = colors.backdropGrainHighlight
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.sublistView(lightPoints, 0, lightCount),
        lightPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PaperGrainPainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark;
}

class _SubtleWarmthPainter extends CustomPainter {
  const _SubtleWarmthPainter(this.colors);

  final ClinicColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final fullRect = Offset.zero & size;
    final radius = math.max(size.width, size.height) * 0.65;

    final topRect = Rect.fromCircle(
      center: Offset(size.width * 0.12, size.height * 0.1),
      radius: radius,
    );
    canvas.drawRect(
      fullRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.warmthTopLeft,
            colors.warmthTopLeft.withValues(alpha: 0),
          ],
        ).createShader(topRect),
    );

    final bottomRect = Rect.fromCircle(
      center: Offset(size.width * 0.88, size.height * 0.88),
      radius: radius,
    );
    canvas.drawRect(
      fullRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.warmthBottomRight,
            colors.warmthBottomRight.withValues(alpha: 0),
          ],
        ).createShader(bottomRect),
    );
  }

  @override
  bool shouldRepaint(covariant _SubtleWarmthPainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark;
}

class _FooterDotMatrixPainter extends CustomPainter {
  const _FooterDotMatrixPainter(this.colors);

  final ClinicColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final bandHeight = (size.height * 0.50).clamp(240.0, 420.0);
    final top = math.max(0.0, size.height - bandHeight);
    final actualHeight = size.height - top;
    if (actualHeight <= 0) return;

    final bandRect = Rect.fromLTWH(0, top, size.width, actualHeight);

    final washPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          colors.backdropWashBottom,
          colors.backdropWashMid,
          colors.backdropWashUpper,
          colors.canvas.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.36, 0.72, 1.0],
      ).createShader(bandRect);
    canvas.drawRect(bandRect, washPaint);

    const spacing = 16.0;
    const radius = 1.15;
    final maxAlpha = colors.isDark ? 0.16 : 0.135;

    final dotPaint = Paint()..style = PaintingStyle.fill;
    final startX = (size.width % spacing) / 2;

    for (var y = size.height - spacing * 0.5; y >= top; y -= spacing) {
      final progress = ((y - top) / actualHeight).clamp(0.0, 1.0);
      final fade = progress * progress * (3 - 2 * progress);
      final alpha = maxAlpha * fade;
      if (alpha < 0.008) continue;

      dotPaint.color = colors.backdropDot.withValues(alpha: alpha);
      for (var x = startX; x <= size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FooterDotMatrixPainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark;
}
