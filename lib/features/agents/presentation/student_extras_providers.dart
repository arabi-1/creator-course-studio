import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_student_learning_extras_repository.dart';
import '../domain/agent_models.dart';
import '../domain/quiz_models.dart';
import '../domain/student_learning_extras_repository.dart';
import '../domain/tutor_message.dart';
import 'ai_service_providers.dart';

class _UnconfiguredStudentExtrasRepository
    implements StudentLearningExtrasRepository {
  const _UnconfiguredStudentExtrasRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<List<TutorMessage>> getTutorMessages({
    required String courseId,
    required String studentId,
  }) async =>
      const [];

  @override
  Future<LessonQuiz?> getPublishedLessonQuiz(String lessonId) async => null;

  @override
  Future<List<QuizAttempt>> getStudentQuizAttempts({
    required String quizId,
    required String studentId,
  }) async =>
      const [];

  @override
  Future<QuizAttempt> submitQuizAttempt({
    required String quizId,
    required String studentId,
    required int score,
    required int total,
  }) async =>
      throw _configError;
}

final studentLearningExtrasRepositoryProvider =
    Provider<StudentLearningExtrasRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredStudentExtrasRepository();
  }
  return SupabaseStudentLearningExtrasRepository(
    ref.watch(supabaseClientProvider),
  );
});

/// Loads and updates a student's AI Tutor chat history for a course.
final tutorMessagesProvider = AsyncNotifierProvider.family<
    TutorMessagesController, List<TutorMessage>, String>(
  TutorMessagesController.new,
);

class TutorMessagesController
    extends FamilyAsyncNotifier<List<TutorMessage>, String> {
  StudentLearningExtrasRepository get _repo =>
      ref.read(studentLearningExtrasRepositoryProvider);

  @override
  Future<List<TutorMessage>> build(String arg) async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const [];
    return ref.watch(studentLearningExtrasRepositoryProvider).getTutorMessages(
          courseId: arg,
          studentId: profile.id,
        );
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.getTutorMessages(courseId: arg, studentId: profile.id),
    );
  }

  /// Sends a student question to `agent-tutor`, refreshes the user's profile
  /// quota counter, and appends the saved message to local chat history.
  Future<TutorAnswerResult> askQuestion(String question) async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) {
      throw const AppAuthException('Please sign in to ask the AI Tutor.');
    }

    final result = await ref.read(agentsRepositoryProvider).askTutor(
          courseId: arg,
          question: question,
        );

    final newMessage = TutorMessage(
      id: result.messageId,
      courseId: arg,
      studentId: profile.id,
      question: question.trim(),
      answer: result.answer,
      citedLessonTitle: result.citedLessonTitle,
      escalated: result.shouldEscalate,
      createdAt: DateTime.now(),
    );

    final current = state.valueOrNull ?? const <TutorMessage>[];
    state = AsyncData([...current, newMessage]);

    // Keep quota bars in sync after every tutor call.
    await ref.read(authControllerProvider.notifier).refreshProfile();
    return result;
  }
}

/// Loads the published quiz for a lesson (if one exists).
final lessonQuizProvider =
    FutureProvider.family<LessonQuiz?, String>((ref, lessonId) async {
  return ref
      .watch(studentLearningExtrasRepositoryProvider)
      .getPublishedLessonQuiz(lessonId);
});

/// Loads and records quiz attempts for a quiz.
final quizAttemptsProvider = AsyncNotifierProvider.family<
    QuizAttemptsController, List<QuizAttempt>, String>(
  QuizAttemptsController.new,
);

class QuizAttemptsController
    extends FamilyAsyncNotifier<List<QuizAttempt>, String> {
  StudentLearningExtrasRepository get _repo =>
      ref.read(studentLearningExtrasRepositoryProvider);

  @override
  Future<List<QuizAttempt>> build(String arg) async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const [];
    return ref
        .watch(studentLearningExtrasRepositoryProvider)
        .getStudentQuizAttempts(quizId: arg, studentId: profile.id);
  }

  Future<QuizAttempt> submitAttempt({
    required int score,
    required int total,
  }) async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) {
      throw const AppAuthException('Please sign in to submit your quiz.');
    }

    final attempt = await _repo.submitQuizAttempt(
      quizId: arg,
      studentId: profile.id,
      score: score,
      total: total,
    );

    final current = state.valueOrNull ?? const <QuizAttempt>[];
    state = AsyncData([attempt, ...current]);
    return attempt;
  }
}
