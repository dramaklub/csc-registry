import 'package:flutter/material.dart';

import 'clinic_backdrop.dart';
import 'clinic_loader.dart';
import 'clinic_theme.dart';

class ClinicTransition extends StatelessWidget {
  const ClinicTransition(this.message, {super.key, this.subtitle});
  final String message;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: c.canvas,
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
                    Text(
                      'CCE SKILLS CLINIC',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: c.inkSubtle,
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
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: c.inkMuted),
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
                              backgroundColor: c.loaderTrack,
                              color: c.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'THE REGISTRY',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: c.accent,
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
  final c = ClinicColors.of(context);
  final (background, ink, icon) = switch (kind) {
    ToastKind.error => (c.dangerBg, c.dangerInk, Icons.error_outline),
    ToastKind.success => (
      c.successBg,
      c.successInk,
      Icons.check_circle_outline,
    ),
    ToastKind.notice => (c.noticeBg, c.noticeInk, Icons.info_outline),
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
        builder: (dialog) {
          final c = ClinicColors.of(dialog);
          return AlertDialog(
            backgroundColor: c.canvas,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            scrollable: true,
            title: Text(
              title,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            content: SizedBox(
              width: 328,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(message, style: TextStyle(color: c.inkMuted)),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: destructive
                          ? (c.isDark
                                ? const Color(0xFFD45B70)
                                : const Color(0xff963e52))
                          : c.accent,
                      foregroundColor: destructive ? Colors.white : c.onAccent,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => Navigator.pop(dialog, true),
                    child: Text(confirmLabel),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: c.isDark
                          ? c.ink
                          : const Color(0xff57426e),
                      side: BorderSide(color: c.outline),
                    ),
                    onPressed: () => Navigator.pop(dialog, false),
                    child: Text(dismissLabel),
                  ),
                ],
              ),
            ),
          );
        },
      ) ??
      false;
}
