import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../domain/agent_models.dart';
import '../domain/agents_repository.dart';

/// Supabase Edge Function client for `agent-course-builder`, `agent-tutor`,
/// and `agent-engagement`.
class SupabaseAgentsRepository implements AgentsRepository {
  SupabaseAgentsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CourseBuilderResult> runCourseBuilder({
    required String lessonId,
    String? transcript,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'agent-course-builder',
        body: {
          'lesson_id': lessonId.trim(),
          if (transcript != null && transcript.trim().isNotEmpty)
            'transcript': transcript.trim(),
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const AppException(
          'Unexpected response format from agent-course-builder.',
        );
      }
      return CourseBuilderResult.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<TutorAnswerResult> askTutor({
    required String courseId,
    required String question,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'agent-tutor',
        body: {
          'course_id': courseId.trim(),
          'question': question.trim(),
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const AppException(
          'Unexpected response format from agent-tutor.',
        );
      }
      return TutorAnswerResult.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<EngagementReportResult> runEngagementScan({
    required String courseId,
    int inactiveDays = 7,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'agent-engagement',
        body: {
          'course_id': courseId.trim(),
          'inactive_days': inactiveDays,
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const AppException(
          'Unexpected response format from agent-engagement.',
        );
      }
      return EngagementReportResult.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }
}
