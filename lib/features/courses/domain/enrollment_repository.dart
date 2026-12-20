import 'course.dart';
import 'course_aggregates.dart';
import 'enrollment.dart';
import 'lesson_progress.dart';

/// Contract for student invite-code lookup, enrollment, and playback progress.
abstract interface class EnrollmentRepository {
  /// Looks up a published, non-flagged course by its case-insensitive invite code.
  /// Returns `null` if no matching course exists.
  Future<Course?> findCourseByInviteCode(String inviteCode);

  /// Enrolls [studentId] in [course], enforcing duplicate checks & creator
  /// student limits, and recording [amountPaidPkr] (simulated PKR checkout).
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  });

  /// Lists all courses the student is enrolled in, bundled with completion stats.
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(String studentId);

  /// Fetches all [LessonProgress] entries for [studentId] within [courseId],
  /// keyed by `lessonId`.
  Future<Map<String, LessonProgress>> getCourseLessonProgress({
    required String courseId,
    required String studentId,
  });

  /// Inserts or updates a student's playback progress for a lesson.
  Future<LessonProgress> upsertLessonProgress({
    required String lessonId,
    required String studentId,
    required int lastPositionSeconds,
    required bool completed,
  });
}
