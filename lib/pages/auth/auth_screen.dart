import 'package:flutter/material.dart';

import '../../widgets/clinic_feedback.dart';
import '../../widgets/clinic_loader.dart';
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
    return Scaffold(
      backgroundColor: const Color(0xFFCAB7E0),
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
                  child: Image.asset(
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
                alignment: const Alignment(0, .78),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: supportsGoogleAuth
                        ? ConstrainedBox(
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
                                  shadowColor: const WidgetStatePropertyAll(
                                    Color(0x5552327B),
                                  ),
                                  overlayColor: const WidgetStatePropertyAll(
                                    Color(0x225B3F91),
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
                        : const Text(
                            'Open The Registry on Android or the web to continue.',
                            textAlign: TextAlign.center,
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
