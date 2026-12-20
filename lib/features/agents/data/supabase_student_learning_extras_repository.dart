import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../domain/quiz_models.dart';
import '../domain/student_learning_extras_repository.dart';
import '../domain/tutor_message.dart';

/// Supabase implementation for Tutor chat history and Lesson Quizzes.
class SupabaseStudentLearningExtrasRepository
    implements StudentLearningExtrasRepository {
  SupabaseStudentLearningExtrasRepository(this._client);

  final SupabaseClient _client;

  static const _tutorMessagesTable = 'tutor_messages';
  static const _quizzesTable = 'quizzes';
  static const _quizAttemptsTable = 'quiz_attempts';

  @override
  Future<List<TutorMessage>> getTutorMessages({
    required String courseId,
    required String studentId,
  }) async {
    try {
      final rows = await _client
          .from(_tutorMessagesTable)
          .select()
          .eq('course_id', courseId)
          .eq('student_id', studentId)
          .order('created_at', ascending: true);

      return (rows as List<dynamic>)
          .map((row) => TutorMessage.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<LessonQuiz?> getPublishedLessonQuiz(String lessonId) async {
    try {
      final data = await _client
          .from(_quizzesTable)
          .select()
          .eq('lesson_id', lessonId)
          .eq('is_published', true)
          .limit(1)
          .maybeSingle();

      if (data == null) return null;
      return LessonQuiz.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<List<QuizAttempt>> getStudentQuizAttempts({
    required String quizId,
    required String studentId,
  }) async {
    try {
      final rows = await _client
          .from(_quizAttemptsTable)
          .select()
          .eq('quiz_id', quizId)
          .eq('student_id', studentId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => QuizAttempt.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<QuizAttempt> submitQuizAttempt({
    required String quizId,
    required String studentId,
    required int score,
    required int total,
  }) async {
    try {
      final inserted = await _client
          .from(_quizAttemptsTable)
          .insert({
            'quiz_id': quizId,
            'student_id': studentId,
            'score': score,
            'total': total,
          })
          .select()
          .single();

      return QuizAttempt.fromJson(inserted);
    } catch (error) {
      throw mapToAppException(error);
    }
  }
}
