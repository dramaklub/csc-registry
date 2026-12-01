import 'dart:async';

import 'package:flutter/material.dart';

class SessionClock extends StatefulWidget {
  const SessionClock({
    super.key,
    required this.start,
    required this.topic,
    required this.notesStarted,
    this.onEnd,
  });
  final DateTime? start;
  final String topic;
  final bool notesStarted;
  final VoidCallback? onEnd;
  @override
  State<SessionClock> createState() => _SessionClockState();
}

class _SessionClockState extends State<SessionClock> {
  late final Timer tick;
  final openedAt = DateTime.now();
  double drag = 0;
  @override
  void initState() {
    super.initState();
    tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.start;
    final duration = DateTime.now().difference(start ?? openedAt);
    String two(int n) => n.toString().padLeft(2, '0');
    final seconds = duration.isNegative ? 0 : duration.inSeconds;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              decoration: BoxDecoration(
                color: const Color(0xffece5f4),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timelapse_rounded,
                    color: Color(0xff5b3f91),
                    size: 36,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Session in progress',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (start == null) const Text('Time since opening this room'),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${two(seconds ~/ 3600)}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}',
                      style: const TextStyle(
                        fontSize: 72,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -2,
                        color: Color(0xff443064),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(widget.topic, textAlign: TextAlign.center),

                  if (widget.onEnd != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: GestureDetector(
                        onVerticalDragStart: (_) => drag = 0,
                        onVerticalDragUpdate: (d) => drag -= d.delta.dy,
                        onVerticalDragEnd: (_) {
                          if (drag >= 32) widget.onEnd?.call();
                        },
                        child: FilledButton.tonalIcon(
                          onPressed: widget.onEnd,
                          icon: const Icon(Icons.keyboard_double_arrow_up),
                          label: const Text('Swipe up to end'),
                        ),
                      ),
                    ),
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
    );
  }
}
