import 'package:flutter/foundation.dart';

/// Immutable model matching `public.tutor_messages`.
@immutable
class TutorMessage {
  const TutorMessage({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.question,
    required this.answer,
    this.citedLessonTitle,
    required this.escalated,
    required this.createdAt,
  });

  final String id;
  final String courseId;
  final String studentId;
  final String question;
  final String answer;
  final String? citedLessonTitle;
  final bool escalated;
  final DateTime createdAt;

  factory TutorMessage.fromJson(Map<String, dynamic> json) {
    return TutorMessage(
      id: json['id'] as String,
      courseId: json['course_id'] as String,
      studentId: json['student_id'] as String,
      question: (json['question'] as String?) ?? '',
      answer: (json['answer'] as String?) ?? '',
      citedLessonTitle: json['cited_lesson_title'] as String?,
      escalated: (json['escalated'] as bool?) ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_id': courseId,
      'student_id': studentId,
      'question': question,
      'answer': answer,
      'cited_lesson_title': citedLessonTitle,
      'escalated': escalated,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
