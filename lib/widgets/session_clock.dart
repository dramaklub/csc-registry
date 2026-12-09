import 'dart:async';

import 'package:flutter/material.dart';

class SessionClock extends StatefulWidget {
  const SessionClock({
    super.key,
    required this.start,
    required this.topic,
    required this.notesStarted,
    this.onEnd,
    this.serverTime,
  });
  final Future<DateTime> Function()? serverTime;
  final DateTime? start;
  final String topic;
  final bool notesStarted;
  final VoidCallback? onEnd;
  @override
  State<SessionClock> createState() => _SessionClockState();
}

class _SessionClockState extends State<SessionClock>
    with WidgetsBindingObserver {
  Timer? tick;
  final elapsed = Stopwatch()..start();
  late DateTime anchor = openedAt;
  int sample = 0;
  DateTime get now => anchor.add(elapsed.elapsed);
  final openedAt = DateTime.now();
  Offset? swipeStart;
  int? pointer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    scheduleTick();
    synchronize();
  }

  void scheduleTick() {
    tick?.cancel();
    final age = now.difference(widget.start ?? openedAt).inMicroseconds;
    final wait =
        Duration.microsecondsPerSecond - age % Duration.microsecondsPerSecond;
    tick = Timer(Duration(microseconds: wait), () {
      setState(() {});
      scheduleTick();
    });
  }

  Future<void> synchronize() async {
    final read = widget.serverTime;
    if (read == null || widget.start == null) return;
    final generation = ++sample;
    final sent = elapsed.elapsed;
    try {
      final time = await read();
      if (!mounted || generation != sample) return;
      final received = elapsed.elapsed;
      anchor = time.subtract(sent + (received - sent) ~/ 2);
      setState(() {});
      scheduleTick();
    } catch (_) {
      // Keep ticking locally while the time service is unreachable.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      scheduleTick();
      synchronize();
    }
  }

  @override
  void didUpdateWidget(SessionClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start) {
      scheduleTick();
      synchronize();
    }
  }

  @override
  void dispose() {
    tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.start;
    final duration = now.difference(start ?? openedAt);
    String two(int n) => n.toString().padLeft(2, '0');
    final seconds = duration.isNegative ? 0 : duration.inSeconds;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (pointer == null) {
          pointer = event.pointer;
          swipeStart = event.position;
        }
      },
      onPointerCancel: (event) {
        if (pointer == event.pointer) pointer = null;
      },
      onPointerUp: (event) {
        if (pointer != event.pointer) return;
        pointer = null;
        final delta = event.position - swipeStart!;
        if (delta.dy < -64 && -delta.dy > delta.dx.abs() * 1.5) {
          widget.onEnd?.call();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 40,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECE5F4),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Session in progress',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (start == null)
                          const Text('Time since opening this room'),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${two(seconds ~/ 3600)}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}',
                            style: const TextStyle(
                              fontSize: 72,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                              color: Color(0xFF443064),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Text(widget.topic, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                  if (widget.notesStarted && widget.onEnd == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: const Text(
                          'Your mentor has started the session notes.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (widget.onEnd != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: OutlinedButton.icon(
                onPressed: widget.onEnd,
                icon: const Icon(Icons.keyboard_double_arrow_up),
                label: const Text('Swipe up to end this session'),
              ),
            ),
        ],
      ),
    );
  }
}
