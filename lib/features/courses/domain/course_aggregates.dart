import 'package:flutter/foundation.dart';

import 'course.dart';
import 'enrollment.dart';
import 'lesson.dart';
import 'lesson_progress.dart';
import 'module.dart';

/// A module bundled with its ordered lessons.
@immutable
class ModuleWithLessons {
  const ModuleWithLessons({
    required this.module,
    required this.lessons,
  });

  final Module module;
  final List<Lesson> lessons;

  ModuleWithLessons copyWith({
    Module? module,
    List<Lesson>? lessons,
  }) {
    return ModuleWithLessons(
      module: module ?? this.module,
      lessons: lessons ?? this.lessons,
    );
  }
}

/// Full course structure including modules and lessons.
@immutable
class CourseDetail {
  const CourseDetail({
    required this.course,
    required this.modules,
  });

  final Course course;
  final List<ModuleWithLessons> modules;

  List<Lesson> get allLessons =>
      modules.expand((entry) => entry.lessons).toList(growable: false);

  int get totalLessonCount =>
      modules.fold<int>(0, (sum, item) => sum + item.lessons.length);
}

/// A student's enrolled course coupled with enrollment metadata & completion stats.
@immutable
class EnrolledCourseItem {
  const EnrolledCourseItem({
    required this.course,
    required this.enrollment,
    required this.totalLessons,
    required this.completedLessons,
    this.progressByLessonId = const <String, LessonProgress>{},
  });

  final Course course;
  final Enrollment enrollment;
  final int totalLessons;
  final int completedLessons;
  final Map<String, LessonProgress> progressByLessonId;

  double get completionRatio {
    if (totalLessons <= 0) return 0;
    return (completedLessons / totalLessons).clamp(0.0, 1.0);
  }

  int get completionPercent => (completionRatio * 100).round();
}
