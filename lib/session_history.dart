class SessionHistory {
  SessionHistory.fromJson(Map<String, dynamic> row)
    : appointmentId = row['appointment_id'] as String,
      requestedAt = DateTime.tryParse(row['requested_at'] as String? ?? ''),
      startedAt = DateTime.tryParse(row['started_at'] as String? ?? ''),
      endedAt = DateTime.tryParse(row['ended_at'] as String? ?? ''),
      sharedNotes = row['shared_notes'] as String,
      isStar = row['is_star'] as bool?,
      remedialScore = row['remedial_score'] as String?,
      feedbackSubmitted = row['feedback_submitted'] as bool,
      feedbackNotes = row['feedback_notes'] as String?,
      canLeaveFeedback = row['can_leave_feedback'] as bool,
      ownRating = row['own_rating'] as int?;

  final String appointmentId, sharedNotes;
  final String? remedialScore, feedbackNotes;
  final bool? isStar;
  final bool feedbackSubmitted, canLeaveFeedback;
  final DateTime? requestedAt, startedAt, endedAt;
  final int? ownRating;
}
