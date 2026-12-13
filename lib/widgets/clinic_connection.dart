import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../clinic_client.dart';
import 'clinic_backdrop.dart';
import 'clinic_feedback.dart';
import 'clinic_motion.dart';
import 'clinic_theme.dart';

Future<bool> clinicReachable() async {
  final client = http.Client();
  try {
    final response = await client
        .get(
          Uri.parse('$clinicUrl/auth/v1/health'),
          headers: {'apikey': clinicPublishableKey},
        )
        .timeout(const Duration(seconds: 3));
    return response.statusCode == 200;
  } finally {
    client.close();
  }
}

class _ConnectionStatus extends InheritedWidget {
  const _ConnectionStatus({
    super.key,
    required this.offline,
    required super.child,
  });
  final bool offline;
  @override
  bool updateShouldNotify(_ConnectionStatus oldWidget) =>
      oldWidget.offline != offline;
}

bool allowOnlineSubmit(BuildContext context) {
  if (context.getInheritedWidgetOfExactType<_ConnectionStatus>()?.offline !=
      true) {
    return true;
  }
  showClinicToast(
    context,
    'You’re offline. Reconnect to submit.',
    kind: ToastKind.notice,
  );
  return false;
}

class ClinicConnection extends StatefulWidget {
  const ClinicConnection({
    super.key,
    required this.child,
    this.probe = clinicReachable,
  });
  final Widget child;
  final Future<bool> Function() probe;
  @override
  State<ClinicConnection> createState() => _ClinicConnectionState();
}

class _ClinicConnectionState extends State<ClinicConnection>
    with WidgetsBindingObserver {
  Timer? timer;
  bool opened = false, checking = false, foreground = true;
  bool? online;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    check();
  }

  Future<void> check() async {
    if (checking || !foreground) return;
    timer?.cancel();
    setState(() => checking = true);
    bool reachable;
    try {
      reachable = await widget.probe();
    } catch (_) {
      reachable = false;
    }
    if (!mounted) return;
    setState(() {
      online = reachable;
      opened = opened || reachable;
      checking = false;
    });
    if (foreground) timer = Timer(Duration(seconds: reachable ? 12 : 4), check);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) {
      check();
    } else {
      timer?.cancel();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final Widget screen;
    if (!opened) {
      if (online == null) {
        screen = const ClinicTransition(
          'Opening The Registry',
          key: ValueKey('launch-loading'),
          subtitle: 'Checking your clinic connection…',
        );
      } else {
        screen = Scaffold(
          key: const ValueKey('launch-offline'),
          backgroundColor: c.canvas,
          body: ClinicBackdrop(
            child: SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 44,
                      color: c.accent,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'You’re offline',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Reconnect to open The Registry.',
                      style: TextStyle(color: c.inkMuted),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: checking ? null : check,
                      child: Text(checking ? 'Checking…' : 'Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    } else {
      screen = _ConnectionStatus(
        key: const ValueKey('launch-open'),
        offline: online == false,
        child: Column(
          children: [
            if (online == false)
              Material(
                color: c.noticeBg,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.wifi_off_rounded,
                          size: 16,
                          color: c.noticeInk,
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            'You’re offline',
                            style: TextStyle(
                              color: c.noticeInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(key: const ValueKey('routes'), child: widget.child),
          ],
        ),
      );
    }
    return ClinicReveal(expand: true, child: screen);
  }
}
