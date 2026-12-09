import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'clinic_client.dart';
import 'session_notifications.dart';

class RequestPush {
  StreamSubscription<String>? refresh;
  StreamSubscription<RemoteMessage>? opened, foreground;
  bool active = true;
  String? token;

  Future<void> start(
    String user,
    void Function(String) navigate,
    void Function(String) announce,
  ) async {
    if (!SessionNotifications.supported) return;
    bool current() => active && db.auth.currentUser?.id == user;
    Future<void> register(String value) async {
      if (!current()) return;
      try {
        await db.rpc(
          'register_request_device',
          params: {'device_token': value},
        );
        token = value;
      } catch (_) {
        debugPrint('Request notification registration is unavailable.');
      }
    }

    void open(RemoteMessage message) {
      final id = message.data['appointment_id'];
      if (current() && message.data['recipient'] == user && id is String) {
        navigate(id);
      }
    }

    try {
      await Firebase.initializeApp();
      if (!current()) return;
      final messaging = FirebaseMessaging.instance;
      opened = FirebaseMessaging.onMessageOpenedApp.listen(open);
      foreground = FirebaseMessaging.onMessage.listen((message) {
        if (current() &&
            message.data['recipient'] == user &&
            message.data['event'] == 'pending') {
          announce(message.notification?.title ?? 'New mentorship request');
        }
      });
      final initial = await messaging.getInitialMessage();
      if (initial != null) open(initial);
      if (!current()) return;
      await messaging.requestPermission();
      if (!current()) return;
      refresh = messaging.onTokenRefresh.listen(register);
      final value = await messaging.getToken();
      if (value != null) await register(value);
    } catch (_) {
      debugPrint('Android push messaging is unavailable.');
    }
  }

  Future<void> unregister() async {
    if (token != null) {
      await db.rpc(
        'unregister_request_device',
        params: {'device_token': token},
      );
    }
  }

  void dispose() {
    active = false;
    refresh?.cancel();
    opened?.cancel();
    foreground?.cancel();
  }
}
