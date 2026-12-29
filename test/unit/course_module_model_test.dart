import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/module.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Course model serialization & edge cases', () {
    test('round-trips complete JSON payload and preserves equality', () {
      final json = <String, dynamic>{
        'id': 'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb',
        'creator_id': '11111111-1111-4111-8111-111111111111',
        'title': 'UI/UX & Figma Design Systems for Global Clients',
        'description': 'Master semantic tokens and Auto Layout 5.0.',
        'price_pkr': 1999,
        'invite_code': 'FIGMA26',
        'thumbnail_url': 'https://example.com/figma26.jpg',
        'is_published': true,
        'is_flagged': false,
        'created_at': '2026-12-25T09:30:00.000Z',
      };

      final course = Course.fromJson(json);
      expect(course.id, 'aaaaaaaa-bbbb-4aaa-8aaa-bbbbbbbbbbbb');
      expect(course.creatorId, '11111111-1111-4111-8111-111111111111');
      expect(course.pricePkr, 1999);
      expect(course.isFree, isFalse);
      expect(course.inviteCode, 'FIGMA26');
      expect(course.thumbnailUrl, 'https://example.com/figma26.jpg');
      expect(course.isPublished, isTrue);
      expect(course.isFlagged, isFalse);

      final reparsed = Course.fromJson(course.toJson());
      expect(reparsed, equals(course));
      expect(reparsed.hashCode, equals(course.hashCode));
    });

    test('handles null/missing optional JSON fields and float price_pkr safely',
        () {
      final minimalJson = <String, dynamic>{
        'id': 'course-minimal',
        'creator_id': 'creator-1',
        'title': null,
        'description': null,
        'price_pkr': 0.0,
        'invite_code': null,
        'thumbnail_url': null,
        'is_published': null,
        'is_flagged': null,
        'created_at': 'not-a-valid-timestamp',
      };

      final course = Course.fromJson(minimalJson);
      expect(course.title, '');
      expect(course.description, '');
      expect(course.pricePkr, 0);
      expect(course.isFree, isTrue);
      expect(course.inviteCode, '');
      expect(course.thumbnailUrl, isNull);
      expect(course.isPublished, isFalse);
      expect(course.isFlagged, isFalse);
    });

    test('copyWith updates fields and supports clearThumbnailUrl', () {
      final base = Course(
        id: 'c-1',
        creatorId: 'u-1',
        title: 'Original',
        description: 'Desc',
        pricePkr: 2499,
        inviteCode: 'PKAI2026',
        thumbnailUrl: 'https://example.com/cover.png',
        isPublished: false,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 1),
      );

      final updated = base.copyWith(
        title: 'Updated Title',
        pricePkr: 0,
        isPublished: true,
        isFlagged: true,
        clearThumbnailUrl: true,
      );

      expect(updated.title, 'Updated Title');
      expect(updated.isFree, isTrue);
      expect(updated.isPublished, isTrue);
      expect(updated.isFlagged, isTrue);
      expect(updated.thumbnailUrl, isNull);
      expect(updated.inviteCode, 'PKAI2026');
    });
  });

  group('Module & CourseDetail aggregate models', () {
    test('Module round-trips JSON and handles null defaults', () {
      final module = Module.fromJson(const {
        'id': 'mod-1',
        'course_id': 'course-1',
        'title': 'Module 1: Tokens',
        'order_index': 2.0,
      });

      expect(module.orderIndex, 2);
      expect(Module.fromJson(module.toJson()), equals(module));
      expect(module.copyWith(title: 'Renamed').title, 'Renamed');

      final fallback = Module.fromJson(const {
        'id': 'mod-2',
        'course_id': 'course-1',
      });
      expect(fallback.title, '');
      expect(fallback.orderIndex, 0);
    });

    test('CourseDetail aggregates ordered lessons across multiple modules', () {
      final course = Course(
        id: 'c-1',
        creatorId: 'u-1',
        title: 'REELS26',
        description: 'Short-form funnel',
        pricePkr: 0,
        inviteCode: 'REELS26',
        isPublished: true,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 1),
      );
      const m1 = Module(
        id: 'm-1',
        courseId: 'c-1',
        title: 'Hooks',
        orderIndex: 1,
      );
      const m2 = Module(
        id: 'm-2',
        courseId: 'c-1',
        title: 'Funnels',
        orderIndex: 2,
      );
      const l1 = Lesson(
        id: 'l-1',
        moduleId: 'm-1',
        title: '3-Second Hook',
        durationSeconds: 300,
        isPublished: true,
        orderIndex: 1,
      );
      const l2 = Lesson(
        id: 'l-2',
        moduleId: 'm-2',
        title: 'Cohort Funnel',
        durationSeconds: 450,
        isPublished: true,
        orderIndex: 1,
      );

      final detail = CourseDetail(
        course: course,
        modules: const [
          ModuleWithLessons(module: m1, lessons: [l1]),
          ModuleWithLessons(module: m2, lessons: [l2]),
        ],
      );

      expect(detail.totalLessonCount, 2);
      expect(detail.allLessons.map((l) => l.id).toList(), ['l-1', 'l-2']);

      final emptyDetail = CourseDetail(course: course, modules: const []);
      expect(emptyDetail.totalLessonCount, 0);
      expect(emptyDetail.allLessons, isEmpty);
    });
  });
}
