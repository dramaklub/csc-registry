import 'package:flutter/material.dart';

import '../../widgets/clinic_feedback.dart';
import '../../widgets/clinic_loader.dart';
import '../../widgets/clinic_theme.dart';
import 'google_auth.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.authenticate = startGoogleAuth});
  final Future<String?> Function() authenticate;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  bool busy = false;
  late final motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      motion.stop();
      motion.value = 0;
    } else if (!motion.isAnimating) {
      motion.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final message = await widget.authenticate();
      if (mounted && message != null) showClinicToast(context, message);
    } catch (_) {
      if (mounted) {
        showClinicToast(
          context,
          'Could not sign in with Google. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Scaffold(
      backgroundColor: c.isDark ? c.canvas : const Color(0xFFCAB7E0),
      body: LayoutBuilder(
        builder: (context, bounds) {
          final height = bounds.maxHeight;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: height * .68,
                child: AnimatedBuilder(
                  animation: motion,
                  child: c.isDark
                      ? CustomPaint(
                          painter: _DarkLoginFieldPainter(color: c.surface),
                        )
                      : Image.asset(
                          'assets/login-purple-field.png',
                          fit: BoxFit.fill,
                        ),
                  builder: (context, child) => Transform.scale(
                    alignment: Alignment.topCenter,
                    scaleX: 1,
                    scaleY: 1 + .03 * Curves.easeInOut.transform(motion.value),
                    child: child,
                  ),
                ),
              ),

              Positioned(
                left: 20,
                right: 20,
                top: 0,
                height: height * .5,
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: const Alignment(0, .75),
                    child: FractionallySizedBox(
                      heightFactor: .53,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/skills-clinic-mark.png',
                              width: 88,
                              height: 88,
                            ),
                            const SizedBox(height: 22),
                            const Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'THE ',
                                    style: TextStyle(color: Color(0xFFFFDE59)),
                                  ),
                                  TextSpan(text: 'REGISTRY'),
                                ],
                              ),
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'The CCE Skills Clinic app for appointments.',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0, .86),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (supportsGoogleAuth)
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 380),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: busy ? null : login,
                                style: ButtonStyle(
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(48, 56),
                                  ),
                                  elevation: WidgetStateProperty.resolveWith(
                                    (states) =>
                                        states.contains(WidgetState.pressed)
                                        ? 0
                                        : 1,
                                  ),
                                  shadowColor: WidgetStatePropertyAll(
                                    c.isDark
                                        ? const Color(0x66000000)
                                        : const Color(0x5552327B),
                                  ),
                                  overlayColor: WidgetStatePropertyAll(
                                    c.isDark
                                        ? const Color(0x26FFDE59)
                                        : const Color(0x225B3F91),
                                  ),
                                  backgroundColor: const WidgetStatePropertyAll(
                                    Colors.white,
                                  ),
                                  foregroundColor: const WidgetStatePropertyAll(
                                    Color(0xFF30313A),
                                  ),
                                ),
                                icon: Image.asset(
                                  'assets/google-g.png',
                                  width: 22,
                                  height: 22,
                                ),
                                label: const Text('Continue with Google'),
                              ),
                            ),
                          )
                        else
                          Text(
                            'Open The Registry on Android or the web to continue.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.isDark ? c.ink : const Color(0xFF242326),
                            ),
                          ),
                        const SizedBox(height: 16),
                        const ClinicThemeToggle(),
                      ],
                    ),
                  ),
                ),
              ),
              if (busy) ...[
                const ModalBarrier(
                  dismissible: false,
                  color: Color(0x3330313A),
                ),
                const Center(child: ClinicLoader()),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DarkLoginFieldPainter extends CustomPainter {
  const _DarkLoginFieldPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final edgeY = size.height * 0.888;
    final controlY = size.height * 1.112;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, edgeY)
      ..quadraticBezierTo(size.width / 2, controlY, 0, edgeY)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_DarkLoginFieldPainter oldDelegate) =>
      oldDelegate.color != color;
}
