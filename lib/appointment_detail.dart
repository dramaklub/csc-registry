import 'appointment_feed.dart';

DateTime clinicClock(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 8));

class MentorWindow {
  MentorWindow.fromJson(Map<String, dynamic> row)
    : day = row['weekday'],
      start = row['start_minute'],
      end = row['end_minute'];
  final int day, start, end;
  bool covers(DateTime local) =>
      local.weekday == day &&
      local.hour * 60 + local.minute >= start &&
      local.hour * 60 + local.minute < end;
}

Uri? publicProfileLink(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

class EligibleMentor {
  EligibleMentor.fromJson(Map<String, dynamic> row)
    : id = row['id'],
      name = [row['first_name'], row['last_name']]
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .join(' '),
      photoUrl = row['photo_url'] as String?,
      socialLinks = _parseLinks(row['social_links'], row['social_url']),
      socialUrl = _parseLinks(row['social_links'], row['social_url']).firstOrNull ?? '',
      contactEmail = (row['contact_email'] as String? ?? '').trim(),
      contactNumber = (row['contact_number'] as String? ?? '').trim(),
      bio = row['bio'] ?? '',
      course = row['course'] ?? '',
      year = row['year_level'],
      specialties = List<String>.from(row['specialties'] ?? const []),
      windows =
          ((row['mentor_weekly_hours'] as List?) ?? const [])
              .cast<Map<String, dynamic>>()
              .map(MentorWindow.fromJson)
              .toList()
            ..sort((a, b) => a.start.compareTo(b.start));

  static List<String> _parseLinks(Object? rawList, Object? rawSingle) {
    final result = <String>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is String) {
          final value = item.trim();
          if (value.isNotEmpty && !result.contains(value)) result.add(value);
        }
      }
    }
    if (rawSingle is String) {
      final value = rawSingle.trim();
      if (value.isNotEmpty && !result.contains(value)) result.add(value);
    }
    return List.unmodifiable(result);
  }

  final String? photoUrl;
  final String id, name, bio, course, socialUrl, contactEmail, contactNumber;
  final List<String> socialLinks;
  final int? year;
  final List<String> specialties;
  final List<MentorWindow> windows;
  String get label => name.isEmpty ? 'Mentor' : name;
  bool get hasContactInfo =>
      contactEmail.isNotEmpty ||
      contactNumber.isNotEmpty ||
      socialLinks.any((u) => publicProfileLink(u) != null);
  List<String> matches(String topic, DateTime local) => [
    if (specialties.contains(topic)) 'Topic match',
    if (windows.any((w) => w.covers(local))) 'Time match',
  ];
}

class RoomMentor {
  RoomMentor.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      name = row['name'] as String,
      isPrimary = row['is_primary'] as bool;
  final String id, name;
  final bool isPrimary;
}

class AppointmentDetail {
  AppointmentDetail.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      topic = row['topic'] as String,
      customTopic = row['custom_topic'] as String?,
      status = parseAppointmentStatus(row['status'] as String),
      menteeId = row['mentee_id'] as String,
      menteeName = row['mentee_name'] as String,
      targetMentorId = row['target_mentor_id'] as String?,
      courseCode = row['course_code'] as String?,
      professorName = row['professor_name'] as String?,
      startedAt = DateTime.tryParse(row['started_at'] as String? ?? ''),
      scheduledAt = row['scheduled_at'] == null
          ? null
          : DateTime.parse(row['scheduled_at'] as String),
      notesStarted = row['notes_started'] == true,
      menteeReady = row['mentee_ready'] as bool,
      mentorReady = row['mentor_ready'] as bool,
      isStar = row['is_star'] as bool?,
      canClaim = row['can_claim'] as bool,
      canJoin = row['can_join'] as bool,
      canReady = row['can_ready'] as bool,
      canFinalize = row['can_finalize'] as bool,
      mentors = List.unmodifiable(
        (row['mentors'] as List).cast<Map<String, dynamic>>().map(
          RoomMentor.fromJson,
        ),
      );
  final String id, topic, menteeId, menteeName;
  final String? customTopic, targetMentorId, courseCode, professorName;
  final AppointmentStatus status;
  final DateTime? scheduledAt, startedAt;
  final bool notesStarted;
  final bool menteeReady, mentorReady, canClaim, canJoin, canReady, canFinalize;
  final bool? isStar;
  final List<RoomMentor> mentors;
}
