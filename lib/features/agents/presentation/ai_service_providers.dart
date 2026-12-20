import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../ai_studio/data/supabase_ai_studio_repository.dart';
import '../../ai_studio/domain/ai_studio_models.dart';
import '../../ai_studio/domain/ai_studio_repository.dart';
import '../data/supabase_agents_repository.dart';
import '../domain/agent_models.dart';
import '../domain/agents_repository.dart';

class _UnconfiguredAiStudioRepository implements AiStudioRepository {
  const _UnconfiguredAiStudioRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<GenAiStudioResult> generateDraft({
    required GenAiStudioMode mode,
    required String courseId,
    String? lessonId,
    required String topicOrTranscript,
  }) async =>
      throw _configError;
}

class _UnconfiguredAgentsRepository implements AgentsRepository {
  const _UnconfiguredAgentsRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<CourseBuilderResult> runCourseBuilder({
    required String lessonId,
    String? transcript,
  }) async =>
      throw _configError;

  @override
  Future<TutorAnswerResult> askTutor({
    required String courseId,
    required String question,
  }) async =>
      throw _configError;

  @override
  Future<EngagementReportResult> runEngagementScan({
    required String courseId,
    int inactiveDays = 7,
  }) async =>
      throw _configError;
}

/// Provides the [AiStudioRepository] wired to the `genai-studio` Edge Function.
final aiStudioRepositoryProvider = Provider<AiStudioRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredAiStudioRepository();
  }
  return SupabaseAiStudioRepository(ref.watch(supabaseClientProvider));
});

/// Provides the [AgentsRepository] wired to `agent-course-builder`,
/// `agent-tutor`, and `agent-engagement`.
final agentsRepositoryProvider = Provider<AgentsRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredAgentsRepository();
  }
  return SupabaseAgentsRepository(ref.watch(supabaseClientProvider));
});
