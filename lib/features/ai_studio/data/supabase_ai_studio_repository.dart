import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../domain/ai_studio_models.dart';
import '../domain/ai_studio_repository.dart';

/// Supabase Edge Function client for `genai-studio`.
class SupabaseAiStudioRepository implements AiStudioRepository {
  SupabaseAiStudioRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<GenAiStudioResult> generateDraft({
    required GenAiStudioMode mode,
    required String courseId,
    String? lessonId,
    required String topicOrTranscript,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'genai-studio',
        body: {
          'mode': mode.apiValue,
          'course_id': courseId,
          if (lessonId != null && lessonId.trim().isNotEmpty)
            'lesson_id': lessonId.trim(),
          'topic_or_transcript': topicOrTranscript.trim(),
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const AppException(
          'Unexpected response format from genai-studio.',
        );
      }
      return GenAiStudioResult.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }
}
