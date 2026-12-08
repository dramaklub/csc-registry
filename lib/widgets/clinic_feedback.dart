import 'package:flutter/material.dart';

import 'clinic_backdrop.dart';
import 'clinic_loader.dart';

class ClinicTransition extends StatelessWidget {
  const ClinicTransition(this.message, {super.key, this.subtitle});
  final String message;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: ClinicBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'CCE SKILLS CLINIC',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: Color(0xFF7E6D91),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ClinicLoader(size: 104, showHalo: true),
                        const SizedBox(height: 24),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF242326),
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF645E69),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 144,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 4,
                              value: reducedMotion ? 0.35 : null,
                              backgroundColor: const Color(0xFFEAE2F3),
                              color: const Color(0xFF5B3F91),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'THE REGISTRY',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: Color(0xFF5B3F91),
                          ),
                        ),
                      ],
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

enum ToastKind { error, success, notice }

void showClinicToast(
  BuildContext context,
  String message, {
  ToastKind kind = ToastKind.error,
}) {
  final (background, ink, icon) = switch (kind) {
    ToastKind.error => (
      const Color(0xFFFBE5E7),
      const Color(0xFF812D40),
      Icons.error_outline,
    ),
    ToastKind.success => (
      const Color(0xFFE0F0E6),
      const Color(0xFF24583B),
      Icons.check_circle_outline,
    ),
    ToastKind.notice => (
      const Color(0xFFEAE1F4),
      const Color(0xFF513377),
      Icons.info_outline,
    ),
  };
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            Icon(icon, color: ink),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: ink)),
            ),
          ],
        ),
      ),
    );
}

Future<bool> confirmClinicAction(
  BuildContext context, {
  required String title,
  required String message,
  required String dismissLabel,
  required String confirmLabel,
  bool destructive = false,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: const Color(0xfffaf9f6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          scrollable: true,
          title: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SizedBox(
            width: 328,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(message),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: destructive
                        ? const Color(0xff963e52)
                        : const Color(0xff59408e),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(confirmLabel),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: const Color(0xff57426e),
                    side: const BorderSide(color: Color(0xff998ba5)),
                  ),
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text(dismissLabel),
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}
