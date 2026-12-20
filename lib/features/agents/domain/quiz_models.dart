import 'package:flutter/foundation.dart';

import 'agent_models.dart';

/// Immutable model matching `public.quizzes`.
@immutable
class LessonQuiz {
  const LessonQuiz({
    required this.id,
    required this.lessonId,
    required this.questions,
    required this.isPublished,
  });

  final String id;
  final String lessonId;
  final List<QuizQuestionDraft> questions;
  final bool isPublished;

  factory LessonQuiz.fromJson(Map<String, dynamic> json) {
    final rawQuestions = (json['questions_json'] as List<dynamic>?) ?? const [];
    return LessonQuiz(
      id: json['id'] as String,
      lessonId: json['lesson_id'] as String,
      questions: rawQuestions
          .whereType<Map<String, dynamic>>()
          .map(QuizQuestionDraft.fromJson)
          .toList(growable: false),
      isPublished: (json['is_published'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lesson_id': lessonId,
      'questions_json': questions.map((q) => q.toJson()).toList(growable: false),
      'is_published': isPublished,
    };
  }
}

/// Immutable model matching `public.quiz_attempts`.
@immutable
class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.quizId,
    required this.studentId,
    required this.score,
    required this.total,
    required this.createdAt,
  });

  final String id;
  final String quizId;
  final String studentId;
  final int score;
  final int total;
  final DateTime createdAt;

  int get percentage => total <= 0 ? 0 : ((score / total) * 100).round();

  bool get passed => percentage >= 50;

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    return QuizAttempt(
      id: json['id'] as String,
      quizId: json['quiz_id'] as String,
      studentId: json['student_id'] as String,
      score: (json['score'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Client-side evaluation breakdown produced by [QuizScorer].
@immutable
class QuizScoreResult {
  const QuizScoreResult({
    required this.score,
    required this.total,
    required this.percentage,
    required this.passed,
    required this.questionCorrectness,
  });

  final int score;
  final int total;
  final int percentage;
  final bool passed;
  final List<bool> questionCorrectness;
}

/// Pure quiz scorer so MCQ grading logic is deterministic and unit-testable.
class QuizScorer {
  const QuizScorer._();

  static QuizScoreResult evaluate({
    required List<QuizQuestionDraft> questions,
    required Map<int, int> selectedOptionByQuestionIndex,
  }) {
    final total = questions.length;
    if (total == 0) {
      return const QuizScoreResult(
        score: 0,
        total: 0,
        percentage: 0,
        passed: false,
        questionCorrectness: <bool>[],
      );
    }

    var score = 0;
    final correctness = <bool>[];
    for (var i = 0; i < total; i++) {
      final chosen = selectedOptionByQuestionIndex[i];
      final isCorrect = chosen != null && chosen == questions[i].correctIndex;
      if (isCorrect) score++;
      correctness.add(isCorrect);
    }

    final percentage = ((score / total) * 100).round();
    return QuizScoreResult(
      score: score,
      total: total,
      percentage: percentage,
      passed: percentage >= 50,
      questionCorrectness: List<bool>.unmodifiable(correctness),
    );
  }
}
