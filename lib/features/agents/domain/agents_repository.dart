import 'agent_models.dart';

/// Contract for invoking the 3 AI Agent Supabase Edge Functions:
/// `agent-course-builder`, `agent-tutor`, and `agent-engagement`.
abstract interface class AgentsRepository {
  /// Chunks & embeds the lesson transcript into `lesson_chunks` and drafts
  /// a summary + 3-question quiz in `approval_inbox` (pending).
  Future<CourseBuilderResult> runCourseBuilder({
    required String lessonId,
    String? transcript,
  });

  /// Asks the pgvector-grounded AI Tutor a question within [courseId].
  Future<TutorAnswerResult> askTutor({
    required String courseId,
    required String question,
  });

  /// Scans enrollments, progress & quizzes for [courseId] and drafts reminders
  /// + weekly cohort summary in `approval_inbox` (pending).
  Future<EngagementReportResult> runEngagementScan({
    required String courseId,
    int inactiveDays = 7,
  });
}
