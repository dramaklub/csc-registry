import 'package:flutter/material.dart';

import 'clinic_loader.dart';

class ClinicTransition extends StatelessWidget {
  const ClinicTransition(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFCCB8DD),
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ClinicLoader(),
            const SizedBox(height: 20),
            Text(message, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    ),
  );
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
