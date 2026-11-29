import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../appointment_repository.dart';
import '../widgets/clinic_loader.dart';

class ScanSessionPage extends StatefulWidget {
  const ScanSessionPage(this.repository, this.roomId, {super.key});
  final AppointmentRepository repository;
  final String roomId;
  @override
  State<ScanSessionPage> createState() => _ScanSessionPageState();
}

class _ScanSessionPageState extends State<ScanSessionPage> {
  static final tokenFormat = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  bool busy = false;
  String? error;
  Future<void> detect(BarcodeCapture capture) async {
    if (!mounted || busy || error != null) return;
    final code = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .where(tokenFormat.hasMatch)
        .firstOrNull;
    if (code == null) {
      setState(() => error = 'This is not a Skills Clinic check-in code.');
      return;
    }
    setState(() => busy = true);
    try {
      final status = await widget.repository.scanQr(widget.roomId, code);
      if (mounted) Navigator.pop(context, status);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error =
              'Check your connection and scan a current code from this room.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan mentor code')),
    body: SafeArea(
      child: busy
          ? const Center(child: ClinicLoader())
          : error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => setState(() => error = null),
                    child: const Text('Scan again'),
                  ),
                ],
              ),
            )
          : MobileScanner(
              onDetect: detect,
              errorBuilder: (context, error) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Camera unavailable. Allow camera access in settings, or return to the room and tap Mark ready.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
    ),
  );
}
