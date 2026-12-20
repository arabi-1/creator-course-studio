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
    final rawOptions = (json['options'] as List<dynamic>?) ?? const [];
    return QuizQuestionDraft(
      question: (json['question'] as String?) ?? '',
      options: rawOptions.map((item) => item.toString()).toList(growable: false),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      explanation: (json['explanation'] as String?) ?? '',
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
    final draft = (json['draft'] as Map<String, dynamic>?) ?? const {};
    final takeaways = (draft['key_takeaways'] as List<dynamic>?) ?? const [];
    final rawQuestions = (draft['questions'] as List<dynamic>?) ?? const [];

    return CourseBuilderResult(
      approvalId: (json['approval_id'] as String?) ?? '',
      lessonId: (json['lesson_id'] as String?) ?? '',
      chunksIndexed: (json['chunks_indexed'] as num?)?.toInt() ?? 0,
      summary: (draft['summary'] as String?) ?? '',
      keyTakeaways:
          takeaways.map((item) => item.toString()).toList(growable: false),
      questions: rawQuestions
          .whereType<Map<String, dynamic>>()
          .map(QuizQuestionDraft.fromJson)
          .toList(growable: false),
      quota: json['quota'] is Map<String, dynamic>
          ? QuotaUsage.fromJson(json['quota'] as Map<String, dynamic>)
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
    return TutorAnswerResult(
      messageId: (json['message_id'] as String?) ?? '',
      answer: (json['answer'] as String?) ?? '',
      citedLessonTitle: json['cited_lesson_title'] as String?,
      confidence: TutorConfidence.fromString(
        (json['confidence'] as String?) ?? 'low',
      ),
      shouldEscalate: (json['should_escalate'] as bool?) ?? false,
      escalationApprovalId: json['escalation_approval_id'] as String?,
      matchedChunksCount: (json['matched_chunks_count'] as num?)?.toInt() ?? 0,
      quota: json['quota'] is Map<String, dynamic>
          ? QuotaUsage.fromJson(json['quota'] as Map<String, dynamic>)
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

  factory EngagementStats.fromJson(Map<String, dynamic> json) {
    return EngagementStats(
      totalEnrolled: (json['total_enrolled'] as num?)?.toInt() ?? 0,
      averageCompletionPercent:
          (json['average_completion_percent'] as num?)?.toInt() ?? 0,
      inactiveCount: (json['inactive_count'] as num?)?.toInt() ?? 0,
      strugglingCount: (json['struggling_count'] as num?)?.toInt() ?? 0,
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
    final draft = (json['draft'] as Map<String, dynamic>?) ?? const {};
    final rawStats = (json['stats'] as Map<String, dynamic>?) ?? const {};
    final rawTargets =
        (json['target_student_ids'] as List<dynamic>?) ?? const [];
    final rawReminders =
        (draft['personalized_reminders'] as List<dynamic>?) ?? const [];

    return EngagementReportResult(
      approvalId: (json['approval_id'] as String?) ?? '',
      stats: EngagementStats.fromJson(rawStats),
      targetStudentIds:
          rawTargets.map((item) => item.toString()).toList(growable: false),
      reminderTitle: (draft['reminder_title'] as String?) ?? '',
      reminderBody: (draft['reminder_body'] as String?) ?? '',
      weeklySummaryReport: (draft['weekly_summary_report'] as String?) ?? '',
      personalizedReminders: rawReminders
          .whereType<Map<String, dynamic>>()
          .map(PersonalizedReminderDraft.fromJson)
          .toList(growable: false),
      quota: json['quota'] is Map<String, dynamic>
          ? QuotaUsage.fromJson(json['quota'] as Map<String, dynamic>)
          : null,
    );
  }
}
