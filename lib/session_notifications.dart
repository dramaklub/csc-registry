import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'appointment_feed.dart';

class SessionNotifications {
  static const channel = MethodChannel('skills_clinic/session_clock');
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static Future<void> sync(Iterable<AppointmentSummary> items) async {
    if (!supported) return;
    final rooms = {
      for (final r in items)
        if (r.section == AppointmentSection.active &&
            r.status == AppointmentStatus.inProgress &&
            r.startedAt != null)
          r.id: r.startedAt!.millisecondsSinceEpoch,
    };
    try {
      await channel.invokeMethod<void>('sync', rooms);
    } on PlatformException {
      /* In-app timing remains available. */
    } on MissingPluginException {
      /* Older installed host. */
    }
  }
}
