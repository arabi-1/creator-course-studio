import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/lesson_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Lesson model serialization & helpers', () {
    test('formats duration across zero, negative, sub-minute, and multi-hour values',
        () {
      Lesson buildWithDuration(int sec, {String? videoUrl}) => Lesson(
            id: 'l-1',
            moduleId: 'm-1',
            title: 'Test Lesson',
            videoUrl: videoUrl,
            durationSeconds: sec,
            isPublished: true,
            orderIndex: 1,
          );

      expect(buildWithDuration(0).formattedDuration, '0:00');
      expect(buildWithDuration(-45).formattedDuration, '0:00');
      expect(buildWithDuration(9).formattedDuration, '0:09');
      expect(buildWithDuration(65).formattedDuration, '1:05');
      expect(buildWithDuration(3723).formattedDuration, '62:03');

      expect(buildWithDuration(10, videoUrl: null).hasVideo, isFalse);
      expect(buildWithDuration(10, videoUrl: '   ').hasVideo, isFalse);
      expect(
        buildWithDuration(10, videoUrl: 'https://cdn.pk/v.mp4').hasVideo,
        isTrue,
      );
    });

    test('round-trips JSON and supports clearing nullable fields via copyWith',
        () {
      final lesson = Lesson.fromJson(const {
        'id': 'l-10',
        'module_id': 'm-10',
        'title': 'Semantic Tokens',
        'video_url': 'https://example.com/video.mp4',
        'duration_seconds': 480,
        'transcript': 'Full transcript text',
        'summary': 'Short summary',
        'is_published': true,
        'order_index': 1,
      });

      expect(Lesson.fromJson(lesson.toJson()), equals(lesson));
      expect(lesson.hashCode, equals(Lesson.fromJson(lesson.toJson()).hashCode));

      final cleared = lesson.copyWith(
        clearVideoUrl: true,
        clearTranscript: true,
        clearSummary: true,
      );
      expect(cleared.videoUrl, isNull);
      expect(cleared.transcript, isNull);
      expect(cleared.summary, isNull);
    });
  });

  group('Enrollment & LessonProgress models', () {
    test('Enrollment handles missing amount_paid_pkr and round-trips JSON', () {
      final enrollment = Enrollment.fromJson(const {
        'id': 'enr-1',
        'course_id': 'c-1',
        'student_id': 's-1',
        'amount_paid_pkr': null,
        'enrolled_at': '2026-12-28T10:00:00.000Z',
      });

      expect(enrollment.amountPaidPkr, 0);
      expect(Enrollment.fromJson(enrollment.toJson()), equals(enrollment));

      final paid = enrollment.copyWith(amountPaidPkr: 1999);
      expect(paid.amountPaidPkr, 1999);
    });

    test('LessonProgress round-trips JSON and clamps EnrolledCourseItem percentages',
        () {
      final progress = LessonProgress.fromJson(const {
        'id': 'lp-1',
        'lesson_id': 'l-1',
        'student_id': 's-1',
        'last_position_seconds': 240.0,
        'completed': false,
        'updated_at': '2026-12-28T11:15:00.000Z',
      });

      expect(progress.lastPositionSeconds, 240);
      expect(progress.completed, isFalse);
      expect(LessonProgress.fromJson(progress.toJson()), equals(progress));

      final course = Course(
        id: 'c-1',
        creatorId: 'u-1',
        title: 'FIGMA26',
        description: '',
        pricePkr: 1999,
        inviteCode: 'FIGMA26',
        isPublished: true,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 1),
      );
      final enrollment = Enrollment(
        id: 'e-1',
        courseId: 'c-1',
        studentId: 's-1',
        amountPaidPkr: 1999,
        enrolledAt: DateTime.utc(2026, 12, 1),
      );

      final zeroLessons = EnrolledCourseItem(
        course: course,
        enrollment: enrollment,
        totalLessons: 0,
        completedLessons: 0,
      );
      expect(zeroLessons.completionRatio, 0.0);
      expect(zeroLessons.completionPercent, 0);

      final overCompleted = EnrolledCourseItem(
        course: course,
        enrollment: enrollment,
        totalLessons: 3,
        completedLessons: 5,
      );
      expect(overCompleted.completionRatio, 1.0);
      expect(overCompleted.completionPercent, 100);
    });
  });
}
