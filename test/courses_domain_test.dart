import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/lesson_progress.dart';
import 'package:creator_course_studio/features/courses/domain/module.dart';
import 'package:creator_course_studio/features/courses/domain/plan_quota_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Course domain models JSON serialization & copyWith', () {
    test('Course fromJson -> toJson -> copyWith round-trip', () {
      final raw = {
        'id': 'course-1',
        'creator_id': 'creator-1',
        'title': 'Freelancing & AI Workflows in Pakistan',
        'description': 'Practical playbook for Pakistani creators.',
        'price_pkr': 2499,
        'invite_code': 'PKAI2026',
        'thumbnail_url': 'https://example.com/thumb.png',
        'is_published': true,
        'is_flagged': false,
        'created_at': '2026-12-20T12:00:00.000Z',
      };

      final course = Course.fromJson(raw);
      expect(course.id, 'course-1');
      expect(course.pricePkr, 2499);
      expect(course.isFree, isFalse);
      expect(course.inviteCode, 'PKAI2026');
      expect(Course.fromJson(course.toJson()), course);

      final updated = course.copyWith(
        pricePkr: 0,
        clearThumbnailUrl: true,
        isPublished: false,
      );
      expect(updated.isFree, isTrue);
      expect(updated.thumbnailUrl, isNull);
      expect(updated.isPublished, isFalse);
    });

    test('Module fromJson -> toJson -> copyWith round-trip', () {
      final raw = {
        'id': 'mod-1',
        'course_id': 'course-1',
        'title': 'Module 1: Positioning',
        'order_index': 1,
      };

      final module = Module.fromJson(raw);
      expect(module.title, 'Module 1: Positioning');
      expect(Module.fromJson(module.toJson()), module);
      expect(module.copyWith(orderIndex: 2).orderIndex, 2);
    });

    test('Lesson fromJson -> toJson -> copyWith & formattedDuration', () {
      final raw = {
        'id': 'lesson-1',
        'module_id': 'mod-1',
        'title': 'Niche Offer Formula',
        'video_url': 'https://example.com/lesson1.mp4',
        'duration_seconds': 425,
        'transcript': 'Assalam-o-Alaikum everyone...',
        'summary': 'Learn the niche offer formula.',
        'is_published': true,
        'order_index': 1,
      };

      final lesson = Lesson.fromJson(raw);
      expect(lesson.hasVideo, isTrue);
      expect(lesson.formattedDuration, '7:05');
      expect(Lesson.fromJson(lesson.toJson()), lesson);

      final cleared = lesson.copyWith(clearVideoUrl: true, durationSeconds: 0);
      expect(cleared.hasVideo, isFalse);
      expect(cleared.formattedDuration, '0:00');
    });

    test('Enrollment fromJson -> toJson -> copyWith round-trip', () {
      final raw = {
        'id': 'enr-1',
        'course_id': 'course-1',
        'student_id': 'student-1',
        'amount_paid_pkr': 2499,
        'enrolled_at': '2026-12-20T14:30:00.000Z',
      };

      final enrollment = Enrollment.fromJson(raw);
      expect(enrollment.amountPaidPkr, 2499);
      expect(Enrollment.fromJson(enrollment.toJson()), enrollment);
      expect(enrollment.copyWith(amountPaidPkr: 0).amountPaidPkr, 0);
    });

    test('LessonProgress fromJson -> toJson -> copyWith & completion stats', () {
      final raw = {
        'id': 'prog-1',
        'lesson_id': 'lesson-1',
        'student_id': 'student-1',
        'last_position_seconds': 185,
        'completed': true,
        'updated_at': '2026-12-20T15:00:00.000Z',
      };

      final progress = LessonProgress.fromJson(raw);
      expect(progress.lastPositionSeconds, 185);
      expect(progress.completed, isTrue);
      expect(LessonProgress.fromJson(progress.toJson()), progress);

      final item = EnrolledCourseItem(
        course: Course(
          id: 'course-1',
          creatorId: 'creator-1',
          title: 'Course',
          description: '',
          pricePkr: 0,
          inviteCode: 'ABCD1234',
          isPublished: true,
          isFlagged: false,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        enrollment: Enrollment(
          id: 'enr-1',
          courseId: 'course-1',
          studentId: 'student-1',
          amountPaidPkr: 0,
          enrolledAt: DateTime.utc(2026, 1, 1),
        ),
        totalLessons: 4,
        completedLessons: 3,
      );
      expect(item.completionRatio, 0.75);
      expect(item.completionPercent, 75);
    });
  });

  group('SubscriptionPlan quota enforcement', () {
    test('Free plan enforces 1 course and 25 students limit', () {
      expect(
        PlanQuotaValidator.canCreateCourse(
          plan: SubscriptionPlan.free,
          existingCourseCount: 0,
        ),
        isTrue,
      );
      expect(
        () => PlanQuotaValidator.validateCourseCreation(
          plan: SubscriptionPlan.free,
          existingCourseCount: 1,
        ),
        throwsA(isA<QuotaExceededException>()),
      );

      expect(
        PlanQuotaValidator.canEnrollStudent(
          creatorPlan: SubscriptionPlan.free,
          currentStudentCount: 24,
        ),
        isTrue,
      );
      expect(
        () => PlanQuotaValidator.validateStudentEnrollment(
          creatorPlan: SubscriptionPlan.free,
          currentStudentCount: 25,
        ),
        throwsA(isA<QuotaExceededException>()),
      );
    });

    test('Creator plan enforces 5 courses and 500 students limit', () {
      expect(
        PlanQuotaValidator.canCreateCourse(
          plan: SubscriptionPlan.creator,
          existingCourseCount: 4,
        ),
        isTrue,
      );
      expect(
        () => PlanQuotaValidator.validateCourseCreation(
          plan: SubscriptionPlan.creator,
          existingCourseCount: 5,
        ),
        throwsA(isA<QuotaExceededException>()),
      );

      expect(
        PlanQuotaValidator.canEnrollStudent(
          creatorPlan: SubscriptionPlan.creator,
          currentStudentCount: 499,
        ),
        isTrue,
      );
      expect(
        () => PlanQuotaValidator.validateStudentEnrollment(
          creatorPlan: SubscriptionPlan.creator,
          currentStudentCount: 500,
        ),
        throwsA(isA<QuotaExceededException>()),
      );
    });

    test('Pro plan allows unlimited courses and enforces 2,000 students limit',
        () {
      expect(
        PlanQuotaValidator.canCreateCourse(
          plan: SubscriptionPlan.pro,
          existingCourseCount: 250,
        ),
        isTrue,
      );
      expect(
        () => PlanQuotaValidator.validateCourseCreation(
          plan: SubscriptionPlan.pro,
          existingCourseCount: 250,
        ),
        returnsNormally,
      );

      expect(
        PlanQuotaValidator.canEnrollStudent(
          creatorPlan: SubscriptionPlan.pro,
          currentStudentCount: 1999,
        ),
        isTrue,
      );
      expect(
        () => PlanQuotaValidator.validateStudentEnrollment(
          creatorPlan: SubscriptionPlan.pro,
          currentStudentCount: 2000,
        ),
        throwsA(isA<QuotaExceededException>()),
      );
    });

    test('generateInviteCode produces 8-char uppercase alphanumeric code', () {
      final code = PlanQuotaValidator.generateInviteCode();
      expect(code.length, 8);
      expect(RegExp(r'^[A-Z0-9]{8}$').hasMatch(code), isTrue);
    });
  });
}
