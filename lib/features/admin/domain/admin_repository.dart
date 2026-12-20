import '../../auth/domain/user_profile.dart';
import '../../courses/domain/course.dart';
import 'moderation_report.dart';

/// Contract for Admin Moderation operations (`profiles`, `courses`, `moderation_reports`).
abstract interface class AdminRepository {
  /// Lists all platform user profiles, newest first.
  Future<List<UserProfile>> getAllProfiles();

  /// Updates a user's `is_suspended` flag.
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  });

  /// Lists all courses on the platform enriched with creator name/email.
  Future<List<AdminCourseItem>> getAllCourses();

  /// Updates a course's `is_flagged` and/or `is_published` moderation fields.
  Future<Course> updateCourseModeration({
    required String courseId,
    bool? isFlagged,
    bool? isPublished,
  });

  /// Permanently removes a policy-violating course.
  Future<void> deleteCourse(String courseId);

  /// Lists all moderation reports, newest first, enriched with course/reporter info.
  Future<List<ModerationReport>> getModerationReports();

  /// Updates a moderation report's status (e.g. `resolved` or `dismissed`).
  Future<ModerationReport> updateReportStatus({
    required String reportId,
    required ModerationReportStatus status,
  });
}
