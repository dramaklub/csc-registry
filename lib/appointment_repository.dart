import 'session_notifications.dart';

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'appointment_feed.dart';
import 'appointment_detail.dart';
import 'session_history.dart';

/// Lifecycle writes always go through the server's validated transaction.
class AppointmentRepository {
  AppointmentRepository(this.client);
  final SupabaseClient client;

  Future<DateTime> serverTime() async =>
      DateTime.parse(await client.rpc<String>('session_clock_now'));

  Future<List<String>> loadTopics() async {
    final rows = await client.from('topics').select('name').order('name');
    final names = rows.map((row) => row['name'] as String).toList();
    if (names.remove('Other')) names.add('Other');
    return names;
  }

  Future<List<EligibleMentor>> loadMentorDirectory() async {
    const fullSelect =
        'id,first_name,last_name,bio,course,year_level,social_url,social_links,contact_email,contact_number,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)';
    const legacySelect =
        'id,first_name,last_name,bio,course,year_level,social_url,photo_url,specialties,mentor_weekly_hours(weekday,start_minute,end_minute)';
    List<dynamic> rows;
    try {
      rows = await client.from('users').select(fullSelect).eq('role', 'mentor');
    } on PostgrestException catch (error) {
      if (error.code != '42703') rethrow;
      rows = await client
          .from('users')
          .select(legacySelect)
          .eq('role', 'mentor');
    }
    return rows
        .cast<Map<String, dynamic>>()
        .map(EligibleMentor.fromJson)
        .toList();
  }

  Future<String> unready(String id) => act('unready', {'appointment_id': id});

  Future<DateTime?> loadRequestedAt(String id) async {
    final row = await client
        .from('appointments')
        .select('created_at')
        .eq('id', id)
        .maybeSingle();
    return DateTime.tryParse(row?['created_at'] as String? ?? '')?.toLocal();
  }

  Future<String?> loadPhotoUrl(String id) async {
    final profile = await client
        .from('users')
        .select('photo_url')
        .eq('id', id)
        .maybeSingle();
    return profile?['photo_url'] as String?;
  }

  Future<String?> loadMentorName(String id) async {
    final row = await client
        .from('users')
        .select('first_name,last_name')
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    final name = [row['first_name'], row['last_name']]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    return name.isEmpty ? null : name;
  }

  /// Missing rooms and rooms hidden by row-level security both return null.
  Future<AppointmentDetail?> loadDetail(String appointmentId) async {
    final row = await client.rpc<Map<String, dynamic>?>(
      'appointment_detail',
      params: {'room_id': appointmentId},
    );
    return row == null ? null : AppointmentDetail.fromJson(row);
  }

  Future<AppointmentFeed> loadFeed() async {
    final viewer = client.auth.currentUser?.id;
    final feed = AppointmentFeed.fromJson(
      await client.rpc<List<dynamic>>('appointment_feed'),
    );
    if (viewer != null && viewer == client.auth.currentUser?.id) {
      unawaited(SessionNotifications.sync(feed.items));
    }
    return feed;
  }

  Future<SessionHistory?> loadSessionHistory(String appointmentId) async {
    final row = await client.rpc<Map<String, dynamic>?>(
      'session_history_detail',
      params: {'room_id': appointmentId},
    );
    return row == null ? null : SessionHistory.fromJson(row);
  }

  Stream<SessionHistory?> watchHistory(String id, Stream<void> refresh) =>
      _watch(
        () => loadSessionHistory(id),
        const Duration(seconds: 5),
        refresh: refresh,
      );

  static int _observerId = 0;

  Stream<AppointmentFeed> watchFeed({
    Duration interval = const Duration(seconds: 5),
  }) => _watch(loadFeed, interval);

  Stream<AppointmentDetail?> watchDetail(String id, {Stream<void>? refresh}) =>
      _watch(
        () => loadDetail(id),
        const Duration(seconds: 2),
        refresh: refresh,
        roomId: id,
      );

  // Signals carry no room data. Always refetch through the role-scoped RPC.
  Stream<T> _watch<T>(
    Future<T> Function() read,
    Duration interval, {
    Stream<void>? refresh,
    String? roomId,
  }) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(interval, 'interval');
    }
    late StreamController<T> output;
    Timer? fallback;
    RealtimeChannel? channel;
    StreamSubscription<void>? local;
    bool stopped = false, loading = false, queued = false, hasSnapshot = false;
    Future<void> reload() async {
      if (stopped) return;
      if (loading) {
        queued = true;
        return;
      }
      loading = true;
      do {
        queued = false;
        try {
          final snapshot = await read();
          if (!stopped) {
            output.add(snapshot);
            hasSnapshot = true;
          }
        } catch (error, stack) {
          if (!stopped && !hasSnapshot) output.addError(error, stack);
        }
      } while (queued && !stopped);
      loading = false;
    }

    output = StreamController<T>(
      onListen: () {
        final user = client.auth.currentUser;
        if (user != null) {
          final observer = _observerId++;
          channel = client.channel('appointment-updates-$observer');
          final updates = channel!;
          if (roomId != null) {
            updates.onPostgresChanges(
              event: PostgresChangeEvent.update,
              schema: 'public',
              table: 'appointments',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'id',
                value: roomId,
              ),
              callback: (_) => reload(),
            );
          }
          // A cancelled request can become unreadable before its row event arrives.
          updates.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'appointment_updates',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: user.id,
            ),
            callback: (_) => reload(),
          );
          updates.subscribe((status, error) {
            if (status == RealtimeSubscribeStatus.subscribed) reload();
          });
        }
        local = refresh?.listen((_) => reload());
        fallback = Timer.periodic(interval, (_) => reload());
        reload();
      },
      onCancel: () async {
        stopped = true;
        fallback?.cancel();
        await local?.cancel();
        final subscribed = channel;
        if (subscribed != null) await client.removeChannel(subscribed);
      },
    );
    return output.stream;
  }

  Stream<List<Map<String, dynamic>>> watchAppointments() => client
      .from('appointments')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false);

  Stream<List<Map<String, dynamic>>> watchMentors(String appointmentId) =>
      client
          .from('participating_mentors')
          .stream(primaryKey: ['id'])
          .eq('appointment_id', appointmentId);

  Future<String> act(String action, Map<String, dynamic> payload) async =>
      await client.rpc(
        'appointment_action',
        params: {'action': action, 'payload': payload},
      ) as String;

  Future<String> create({
    required String topic,
    String? customTopic,
    String? targetMentorId,
    DateTime? scheduledAt,
    String? courseCode,
    String? professorName,
    bool isStar = false,
  }) => act('create', {
    'topic': topic,
    'custom_topic': customTopic,
    'target_mentor_id': targetMentorId,
    'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
    'course_code': courseCode,
    'professor_name': professorName,
    'is_star': isStar,
  });

  Future<String> claim(String id) => act('claim', {'appointment_id': id});
  Future<String> join(String id) => act('join', {'appointment_id': id});
  Future<String> ready(String id) => act('ready', {'appointment_id': id});

  Future<String> cancel(String id) => act('cancel', {'appointment_id': id});
  Future<String> retarget(String id, String? mentorId) =>
      act('retarget', {'appointment_id': id, 'target_mentor_id': mentorId});
  Future<String> finalize(
    String id,
    String notes,
    int rating, {
    String? remedialScore,
  }) => act('finalize', {
    'appointment_id': id,
    'notes': notes,
    'rating': rating,
    'remedial_score': remedialScore,
  });
  Future<String> feedback(String id, int rating, {String? notes}) =>
      act('feedback', {'appointment_id': id, 'rating': rating, 'notes': notes});
}
