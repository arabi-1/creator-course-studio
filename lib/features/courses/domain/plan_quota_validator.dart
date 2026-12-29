import 'dart:math';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';

/// Enforces [SubscriptionPlan] quotas for courses and student enrollments.
class PlanQuotaValidator {
  const PlanQuotaValidator._();

  static const String _inviteAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int maxCoursePricePkr = 5000000;
  static final RegExp _inviteCodePattern = RegExp(r'^[A-Z0-9]{4,12}$');
  static final RegExp _dangerousTagPattern =
      RegExp(r'<\s*/?\s*script\b', caseSensitive: false);

  /// Normalizes a user-entered invite code by trimming whitespace and uppercasing.
  static String normalizeInviteCode(String raw) => raw.trim().toUpperCase();

  /// Validates an invite code input string. Returns `null` when valid, or a
  /// user-facing error message when empty, malformed, or containing injection characters.
  static String? validateInviteCode(String? raw) {
    final normalized = normalizeInviteCode(raw ?? '');
    if (normalized.isEmpty) {
      return 'Enter a valid invite code.';
    }
    if (normalized.length < 4 || normalized.length > 12) {
      return 'Invite code must be 4 to 12 characters.';
    }
    if (!_inviteCodePattern.hasMatch(normalized)) {
      return 'Invite code can only contain letters and numbers.';
    }
    return null;
  }

  /// Validates a PKR course price string (`0` for free up to [maxCoursePricePkr]).
  static String? validatePkrPrice(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Enter 0 or a positive PKR amount.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Enter 0 or a positive PKR amount.';
    }
    if (parsed > maxCoursePricePkr) {
      return 'Price cannot exceed PKR $maxCoursePricePkr.';
    }
    return null;
  }

  /// Validates safe text titles (rejects blank, oversized, or `<script>` XSS tags).
  static String? validateSafeTitle(
    String? raw, {
    int minLength = 3,
    int maxLength = 140,
    String fieldLabel = 'title',
  }) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.length < minLength) {
      return 'Enter a $fieldLabel with at least $minLength characters.';
    }
    if (trimmed.length > maxLength) {
      return 'Keep $fieldLabel under $maxLength characters.';
    }
    if (_dangerousTagPattern.hasMatch(trimmed)) {
      return 'HTML script tags are not allowed.';
    }
    return null;
  }

  /// Returns remaining monthly AI Tutor questions for [plan] given [used].
  static int remainingTutorQuestions({
    required SubscriptionPlan plan,
    required int used,
  }) {
    final safeUsed = used < 0 ? 0 : used;
    final limit = plan.maxTutorQuestionsPerMonth;
    return (limit - safeUsed).clamp(0, limit);
  }

  /// Returns `true` when the user still has monthly AI Tutor quota available.
  static bool canAskTutorQuestion({
    required SubscriptionPlan plan,
    required int used,
  }) {
    return remainingTutorQuestions(plan: plan, used: used) > 0;
  }

  /// Throws [QuotaExceededException] when monthly AI Tutor quota is exhausted.
  static void validateTutorQuestionQuota({
    required SubscriptionPlan plan,
    required int used,
  }) {
    if (!canAskTutorQuestion(plan: plan, used: used)) {
      throw QuotaExceededException(
        'Monthly AI Tutor question limit reached '
        '(${plan.maxTutorQuestionsPerMonth}/${plan.maxTutorQuestionsPerMonth} '
        'on ${plan.label} plan).',
        code: 'tutor_quota_exceeded',
      );
    }
  }

  /// Returns remaining monthly AI Studio / Agent generations for [plan].
  static int remainingAiGenerations({
    required SubscriptionPlan plan,
    required int used,
  }) {
    final safeUsed = used < 0 ? 0 : used;
    final limit = plan.maxAiGenerationsPerMonth;
    return (limit - safeUsed).clamp(0, limit);
  }

  /// Returns `true` when the creator still has monthly AI generation quota.
  static bool canRunAiGeneration({
    required SubscriptionPlan plan,
    required int used,
  }) {
    return remainingAiGenerations(plan: plan, used: used) > 0;
  }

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
