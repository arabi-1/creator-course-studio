import 'dart:math';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';

/// Enforces [SubscriptionPlan] quotas for courses and student enrollments.
class PlanQuotaValidator {
  const PlanQuotaValidator._();

  static const String _inviteAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Returns `true` if a creator on [plan] with [existingCourseCount] courses
  /// is permitted to create another course.
  static bool canCreateCourse({
    required SubscriptionPlan plan,
    required int existingCourseCount,
  }) {
    final limit = plan.maxCourses;
    if (limit == null) return true; // Pro plan: unlimited courses
    return existingCourseCount < limit;
  }

  /// Throws [QuotaExceededException] when the creator has reached their
  /// [SubscriptionPlan.maxCourses] limit.
  static void validateCourseCreation({
    required SubscriptionPlan plan,
    required int existingCourseCount,
  }) {
    if (!canCreateCourse(
      plan: plan,
      existingCourseCount: existingCourseCount,
    )) {
      throw QuotaExceededException(
        'Your ${plan.label} plan allows up to ${plan.maxCourses} '
        '${plan.maxCourses == 1 ? 'course' : 'courses'}. '
        'Upgrade your plan to publish more courses.',
        code: 'course_limit_reached',
      );
    }
  }

  /// Returns `true` if a creator on [creatorPlan] with [currentStudentCount]
  /// total enrollments can accept another student enrollment.
  static bool canEnrollStudent({
    required SubscriptionPlan creatorPlan,
    required int currentStudentCount,
  }) {
    return currentStudentCount < creatorPlan.maxStudents;
  }

  /// Throws [QuotaExceededException] when a creator has reached their
  /// [SubscriptionPlan.maxStudents] capacity.
  static void validateStudentEnrollment({
    required SubscriptionPlan creatorPlan,
    required int currentStudentCount,
  }) {
    if (!canEnrollStudent(
      creatorPlan: creatorPlan,
      currentStudentCount: currentStudentCount,
    )) {
      throw QuotaExceededException(
        'This course has reached the creator\'s ${creatorPlan.label} plan '
        'student limit (${creatorPlan.maxStudents} students).',
        code: 'student_limit_reached',
      );
    }
  }

  /// Generates an 8-character uppercase alphanumeric invite code avoiding
  /// ambiguous characters (0/O, 1/I).
  static String generateInviteCode({Random? random}) {
    final rng = random ?? Random.secure();
    return List.generate(
      8,
      (_) => _inviteAlphabet[rng.nextInt(_inviteAlphabet.length)],
    ).join();
  }
}
