import 'package:flutter/foundation.dart';

import '../../ai_studio/domain/ai_studio_models.dart';

/// Immutable MCQ draft returned by Course Builder & GenAI Studio quiz mode.
@immutable
class QuizQuestionDraft {
  const QuizQuestionDraft({
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation = '',
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  factory QuizQuestionDraft.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] is List
        ? json['options'] as List<dynamic>
        : const <dynamic>[];
    final rawIdx = json['correct_index'];
    final safeIdx = rawIdx is num
        ? rawIdx.toInt()
        : (rawIdx is String ? int.tryParse(rawIdx.trim()) ?? 0 : 0);

    return QuizQuestionDraft(
      question: json['question'] is String ? json['question'] as String : '',
      options:
          rawOptions.map((item) => item.toString()).toList(growable: false),
      correctIndex: safeIdx,
      explanation:
          json['explanation'] is String ? json['explanation'] as String : '',
    );
  }

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'correct_index': correctIndex,
        'explanation': explanation,
      };
}

/// Typed response from `agent-course-builder`.
@immutable
class CourseBuilderResult {
  const CourseBuilderResult({
    required this.approvalId,
    required this.lessonId,
    required this.chunksIndexed,
    required this.summary,
    required this.keyTakeaways,
    required this.questions,
    this.quota,
  });

  final String approvalId;
  final String lessonId;
  final int chunksIndexed;
  final String summary;
  final List<String> keyTakeaways;
  final List<QuizQuestionDraft> questions;
  final QuotaUsage? quota;

  factory CourseBuilderResult.fromJson(Map<String, dynamic> json) {
    final rawDraft = json['draft'];
    final draft = rawDraft is Map
        ? Map<String, dynamic>.from(rawDraft)
        : const <String, dynamic>{};
    final takeaways = draft['key_takeaways'] is List
        ? draft['key_takeaways'] as List<dynamic>
        : const <dynamic>[];
    final rawQuestions = draft['questions'] is List
        ? draft['questions'] as List<dynamic>
        : const <dynamic>[];
    final rawChunks = json['chunks_indexed'];
    final safeChunks = rawChunks is num
        ? rawChunks.toInt()
        : (rawChunks is String ? int.tryParse(rawChunks.trim()) ?? 0 : 0);
    final rawQuota = json['quota'];

    return CourseBuilderResult(
      approvalId:
          json['approval_id'] is String ? json['approval_id'] as String : '',
      lessonId: json['lesson_id'] is String ? json['lesson_id'] as String : '',
      chunksIndexed: safeChunks,
      summary: draft['summary'] is String ? draft['summary'] as String : '',
      keyTakeaways:
          takeaways.map((item) => item.toString()).toList(growable: false),
      questions: rawQuestions
          .whereType<Map>()
          .map((item) => QuizQuestionDraft.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false),
      quota: rawQuota is Map
          ? QuotaUsage.fromJson(Map<String, dynamic>.from(rawQuota))
          : null,
    );
  }
}

/// Confidence levels returned by `agent-tutor`.
enum TutorConfidence {
  high('high'),
  low('low');

  const TutorConfidence(this.value);
  final String value;

  static TutorConfidence fromString(String value) {
    return value.toLowerCase() == 'high'
        ? TutorConfidence.high
        : TutorConfidence.low;
  }
}

/// Typed response from `agent-tutor`.
@immutable
class TutorAnswerResult {
  const TutorAnswerResult({
    required this.messageId,
    required this.answer,
    this.citedLessonTitle,
    required this.confidence,
    required this.shouldEscalate,
    this.escalationApprovalId,
    required this.matchedChunksCount,
    this.quota,
  });

  final String messageId;
  final String answer;
  final String? citedLessonTitle;
  final TutorConfidence confidence;
  final bool shouldEscalate;
  final String? escalationApprovalId;
  final int matchedChunksCount;
  final QuotaUsage? quota;

  factory TutorAnswerResult.fromJson(Map<String, dynamic> json) {
    final rawMatched = json['matched_chunks_count'];
    final safeMatched = rawMatched is num
        ? rawMatched.toInt()
        : (rawMatched is String ? int.tryParse(rawMatched.trim()) ?? 0 : 0);
    final rawEscalate = json['should_escalate'];
    final safeEscalate = rawEscalate is bool
        ? rawEscalate
        : (rawEscalate is String && rawEscalate.toLowerCase() == 'true');
    final rawQuota = json['quota'];

    return TutorAnswerResult(
      messageId:
          json['message_id'] is String ? json['message_id'] as String : '',
      answer: json['answer'] is String ? json['answer'] as String : '',
      citedLessonTitle: json['cited_lesson_title'] is String
          ? json['cited_lesson_title'] as String
          : null,
      confidence: TutorConfidence.fromString(
        json['confidence'] is String ? json['confidence'] as String : 'low',
      ),
      shouldEscalate: safeEscalate,
      escalationApprovalId: json['escalation_approval_id'] is String
          ? json['escalation_approval_id'] as String
          : null,
      matchedChunksCount: safeMatched,
      quota: rawQuota is Map
          ? QuotaUsage.fromJson(Map<String, dynamic>.from(rawQuota))
          : null,
    );
  }
}

/// Cohort health statistics returned by `agent-engagement`.
@immutable
class EngagementStats {
  const EngagementStats({
    required this.totalEnrolled,
    required this.averageCompletionPercent,
    required this.inactiveCount,
    required this.strugglingCount,
  });

  final int totalEnrolled;
  final int averageCompletionPercent;
  final int inactiveCount;
  final int strugglingCount;

  static int _asInt(Object? raw) {
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim()) ?? 0;
    return 0;
  }

  factory EngagementStats.fromJson(Map<String, dynamic> json) {
    return EngagementStats(
      totalEnrolled: _asInt(json['total_enrolled']),
      averageCompletionPercent: _asInt(json['average_completion_percent']),
      inactiveCount: _asInt(json['inactive_count']),
      strugglingCount: _asInt(json['struggling_count']),
    );
  }
}

/// Personalized reminder draft for an individual student.
@immutable
class PersonalizedReminderDraft {
  const PersonalizedReminderDraft({
    required this.studentId,
    required this.studentName,
    required this.reason,
    required this.title,
    required this.body,
  });

  final String studentId;
  final String studentName;
  final String reason;
  final String title;
  final String body;

  factory PersonalizedReminderDraft.fromJson(Map<String, dynamic> json) {
    return PersonalizedReminderDraft(
      studentId: (json['student_id'] as String?) ?? '',
      studentName: (json['student_name'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
    );
  }
}

/// Typed response from `agent-engagement`.
@immutable
class EngagementReportResult {
  const EngagementReportResult({
    required this.approvalId,
    required this.stats,
    required this.targetStudentIds,
    required this.reminderTitle,
    required this.reminderBody,
    required this.weeklySummaryReport,
    required this.personalizedReminders,
    this.quota,
  });

  final String approvalId;
  final EngagementStats stats;
  final List<String> targetStudentIds;
  final String reminderTitle;
  final String reminderBody;
  final String weeklySummaryReport;
  final List<PersonalizedReminderDraft> personalizedReminders;
  final QuotaUsage? quota;

  factory EngagementReportResult.fromJson(Map<String, dynamic> json) {
    final draft = json['draft'] is Map
        ? Map<String, dynamic>.from(json['draft'] as Map)
        : const <String, dynamic>{};
    final rawStats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : const <String, dynamic>{};
    final rawTargets = json['target_student_ids'] is List
        ? json['target_student_ids'] as List<dynamic>
        : const <dynamic>[];
    final rawReminders = draft['personalized_reminders'] is List
        ? draft['personalized_reminders'] as List<dynamic>
        : const <dynamic>[];
    final rawQuota = json['quota'];

    return EngagementReportResult(
      approvalId:
          json['approval_id'] is String ? json['approval_id'] as String : '',
      stats: EngagementStats.fromJson(rawStats),
      targetStudentIds:
          rawTargets.map((item) => item.toString()).toList(growable: false),
      reminderTitle: draft['reminder_title'] is String
          ? draft['reminder_title'] as String
          : '',
      reminderBody: draft['reminder_body'] is String
          ? draft['reminder_body'] as String
          : '',
      weeklySummaryReport: draft['weekly_summary_report'] is String
          ? draft['weekly_summary_report'] as String
          : '',
      personalizedReminders: rawReminders
          .whereType<Map>()
          .map(
            (item) => PersonalizedReminderDraft.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false),
      quota: rawQuota is Map
          ? QuotaUsage.fromJson(Map<String, dynamic>.from(rawQuota))
          : null,
    );
  }
}
