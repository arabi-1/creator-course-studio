import 'quiz_models.dart';
import 'tutor_message.dart';

/// Contract for Student AI Tutor chat history and Lesson Quizzes.
abstract interface class StudentLearningExtrasRepository {
  /// Fetches a student's AI Tutor Q&A history for [courseId], oldest first.
  Future<List<TutorMessage>> getTutorMessages({
    required String courseId,
    required String studentId,
  });

  /// Fetches the published quiz for [lessonId], or `null` if none exists.
  Future<LessonQuiz?> getPublishedLessonQuiz(String lessonId);

  /// Fetches previous attempts by [studentId] on [quizId], newest first.
  Future<List<QuizAttempt>> getStudentQuizAttempts({
    required String quizId,
    required String studentId,
  });

  /// Saves a scored quiz attempt to `public.quiz_attempts`.
  Future<QuizAttempt> submitQuizAttempt({
    required String quizId,
    required String studentId,
    required int score,
    required int total,
  });
}
