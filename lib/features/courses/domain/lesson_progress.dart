import 'package:flutter/foundation.dart';

/// Immutable domain model matching `public.lesson_progress`.
@immutable
class LessonProgress {
  const LessonProgress({
    required this.id,
    required this.lessonId,
    required this.studentId,
    required this.lastPositionSeconds,
    required this.completed,
    required this.updatedAt,
  });

  final String id;
  final String lessonId;
  final String studentId;
  final int lastPositionSeconds;
  final bool completed;
  final DateTime updatedAt;

  factory LessonProgress.fromJson(Map<String, dynamic> json) {
    return LessonProgress(
      id: json['id'] as String,
      lessonId: json['lesson_id'] as String,
      studentId: json['student_id'] as String,
      lastPositionSeconds:
          (json['last_position_seconds'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as bool?) ?? false,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lesson_id': lessonId,
      'student_id': studentId,
      'last_position_seconds': lastPositionSeconds,
      'completed': completed,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  LessonProgress copyWith({
    String? id,
    String? lessonId,
    String? studentId,
    int? lastPositionSeconds,
    bool? completed,
    DateTime? updatedAt,
  }) {
    return LessonProgress(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      studentId: studentId ?? this.studentId,
      lastPositionSeconds: lastPositionSeconds ?? this.lastPositionSeconds,
      completed: completed ?? this.completed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LessonProgress &&
        other.id == id &&
        other.lessonId == lessonId &&
        other.studentId == studentId &&
        other.lastPositionSeconds == lastPositionSeconds &&
        other.completed == completed &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        lessonId,
        studentId,
        lastPositionSeconds,
        completed,
        updatedAt,
      );
}
