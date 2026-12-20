import 'ai_studio_models.dart';

/// Contract for invoking the `genai-studio` Supabase Edge Function.
abstract interface class AiStudioRepository {
  Future<GenAiStudioResult> generateDraft({
    required GenAiStudioMode mode,
    required String courseId,
    String? lessonId,
    required String topicOrTranscript,
  });
}
