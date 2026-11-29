import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../appointment_repository.dart';
import '../widgets/clinic_loader.dart';

class MentorQrPage extends StatefulWidget {
  const MentorQrPage(this.repository, this.roomId, {super.key});
  final AppointmentRepository repository;
  final String roomId;
  @override
  State<MentorQrPage> createState() => _MentorQrPageState();
}

class _MentorQrPageState extends State<MentorQrPage> {
  Timer? expiry;
  late Future<({String token, DateTime expiresAt})> code = load();
  Future<({String token, DateTime expiresAt})> load() async {
    final result = await widget.repository.issueQr(widget.roomId);
    if (mounted) {
      expiry?.cancel();
      expiry = Timer(result.expiresAt.difference(DateTime.now()), () {
        if (mounted) setState(() {});
      });
    }
    return result;
  }

  @override
  void dispose() {
    expiry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Session check-in')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: FutureBuilder(
            future: code,
            builder: (context, s) {
              if (s.connectionState == ConnectionState.waiting) {
                return const ClinicLoader();
              }
              final value = s.data;
              if (value == null || !value.expiresAt.isAfter(DateTime.now())) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      value == null
                          ? 'Unable to load a code for this room.'
                          : 'This code has expired.',
                    ),
                    TextButton(
                      onPressed: () => setState(() => code = load()),
                      child: const Text('Request code'),
                    ),
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Scan from the mentee’s session room',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: QrImageView(
                        data: value.token,
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.all(20),
                        semanticsLabel: 'Session check-in QR code',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Valid until ${TimeOfDay.fromDateTime(value.expiresAt.toLocal()).format(context)}',
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
