import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../domain/course.dart';
import '../domain/course_aggregates.dart';
import '../domain/enrollment.dart';
import '../domain/enrollment_repository.dart';
import '../domain/lesson_progress.dart';
import '../domain/plan_quota_validator.dart';

/// Supabase-backed implementation of [EnrollmentRepository].
class SupabaseEnrollmentRepository implements EnrollmentRepository {
  SupabaseEnrollmentRepository(this._client);

  final SupabaseClient _client;

  static const _profilesTable = 'profiles';
  static const _coursesTable = 'courses';
  static const _modulesTable = 'modules';
  static const _lessonsTable = 'lessons';
  static const _enrollmentsTable = 'enrollments';
  static const _lessonProgressTable = 'lesson_progress';

  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async {
    final normalized = inviteCode.trim().toUpperCase();
    if (normalized.isEmpty) return null;

    try {
      final data = await _client
          .from(_coursesTable)
          .select()
          .ilike('invite_code', normalized)
          .eq('is_published', true)
          .eq('is_flagged', false)
          .maybeSingle();

      if (data == null) return null;
      return Course.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) async {
    try {
      // 1. Check duplicate enrollment first for a friendly message.
      final existing = await _client
          .from(_enrollmentsTable)
          .select('id')
          .eq('course_id', course.id)
          .eq('student_id', studentId)
          .maybeSingle();

      if (existing != null) {
        throw AppException(
          'You are already enrolled in "${course.title}".',
          code: 'already_enrolled',
        );
      }

      // 2. Enforce creator's SubscriptionPlan student limit whenever profile
      //    and enrollment counts are readable under the current RLS session.
      await _checkCreatorStudentLimitIfAccessible(course.creatorId);

      // 3. Record enrollment (including simulated PKR checkout payment).
      final inserted = await _client
          .from(_enrollmentsTable)
          .insert({
            'course_id': course.id,
            'student_id': studentId,
            'amount_paid_pkr': amountPaidPkr < 0 ? 0 : amountPaidPkr,
          })
          .select()
          .single();

      return Enrollment.fromJson(inserted);
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw AppException(
          'You are already enrolled in "${course.title}".',
          code: 'already_enrolled',
          cause: error,
        );
      }
      throw mapToAppException(error);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async {
    try {
      final enrollmentRows = await _client
          .from(_enrollmentsTable)
          .select()
          .eq('student_id', studentId)
          .order('enrolled_at', ascending: false);

      final enrollments = (enrollmentRows as List<dynamic>)
          .map((row) => Enrollment.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);

      if (enrollments.isEmpty) return const [];

      final courseIds =
          enrollments.map((e) => e.courseId).toList(growable: false);

      final courseRows = await _client
          .from(_coursesTable)
          .select()
          .inFilter('id', courseIds);

      final coursesById = <String, Course>{
        for (final raw in courseRows as List<dynamic>)
          (raw as Map<String, dynamic>)['id'] as String: Course.fromJson(raw),
      };

      // Fetch modules -> lessons -> student progress to compute completion bars.
      final moduleRows = await _client
          .from(_modulesTable)
          .select('id, course_id')
          .inFilter('course_id', courseIds);

      final moduleToCourse = <String, String>{};
      final moduleIds = <String>[];
      for (final raw in moduleRows as List<dynamic>) {
        final map = raw as Map<String, dynamic>;
        final moduleId = map['id'] as String;
        final courseId = map['course_id'] as String;
        moduleToCourse[moduleId] = courseId;
        moduleIds.add(moduleId);
      }

      final lessonIdsByCourse = <String, List<String>>{};
      final allLessonIds = <String>[];

      if (moduleIds.isNotEmpty) {
        final lessonRows = await _client
            .from(_lessonsTable)
            .select('id, module_id')
            .inFilter('module_id', moduleIds)
            .eq('is_published', true);

        for (final raw in lessonRows as List<dynamic>) {
          final map = raw as Map<String, dynamic>;
          final lessonId = map['id'] as String;
          final moduleId = map['module_id'] as String;
          final courseId = moduleToCourse[moduleId];
          if (courseId != null) {
            lessonIdsByCourse.putIfAbsent(courseId, () => []).add(lessonId);
            allLessonIds.add(lessonId);
          }
        }
      }

      final progressByLessonId = <String, LessonProgress>{};
      if (allLessonIds.isNotEmpty) {
        final progressRows = await _client
            .from(_lessonProgressTable)
            .select()
            .eq('student_id', studentId)
            .inFilter('lesson_id', allLessonIds);

        for (final raw in progressRows as List<dynamic>) {
          final progress = LessonProgress.fromJson(raw as Map<String, dynamic>);
          progressByLessonId[progress.lessonId] = progress;
        }
      }

      final items = <EnrolledCourseItem>[];
      for (final enrollment in enrollments) {
        final course = coursesById[enrollment.courseId];
        if (course == null) continue;

        final courseLessonIds =
            lessonIdsByCourse[course.id] ?? const <String>[];
        final courseProgress = <String, LessonProgress>{};
        var completedCount = 0;

        for (final lessonId in courseLessonIds) {
          final progress = progressByLessonId[lessonId];
          if (progress != null) {
            courseProgress[lessonId] = progress;
            if (progress.completed) completedCount++;
          }
        }

        items.add(
          EnrolledCourseItem(
            course: course,
            enrollment: enrollment,
            totalLessons: courseLessonIds.length,
            completedLessons: completedCount,
            progressByLessonId: courseProgress,
          ),
        );
      }

      return items;
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Map<String, LessonProgress>> getCourseLessonProgress({
    required String courseId,
    required String studentId,
  }) async {
    try {
      final moduleRows = await _client
          .from(_modulesTable)
          .select('id')
          .eq('course_id', courseId);

      final moduleIds = (moduleRows as List<dynamic>)
          .map((row) => (row as Map<String, dynamic>)['id'] as String)
          .toList(growable: false);

      if (moduleIds.isEmpty) return const {};

      final lessonRows = await _client
          .from(_lessonsTable)
          .select('id')
          .inFilter('module_id', moduleIds);

      final lessonIds = (lessonRows as List<dynamic>)
          .map((row) => (row as Map<String, dynamic>)['id'] as String)
          .toList(growable: false);

      if (lessonIds.isEmpty) return const {};

      final progressRows = await _client
          .from(_lessonProgressTable)
          .select()
          .eq('student_id', studentId)
          .inFilter('lesson_id', lessonIds);

      return <String, LessonProgress>{
        for (final raw in progressRows as List<dynamic>)
          (raw as Map<String, dynamic>)['lesson_id'] as String:
              LessonProgress.fromJson(raw),
      };
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<LessonProgress> upsertLessonProgress({
    required String lessonId,
    required String studentId,
    required int lastPositionSeconds,
    required bool completed,
  }) async {
    try {
      final upserted = await _client
          .from(_lessonProgressTable)
          .upsert(
            {
              'lesson_id': lessonId,
              'student_id': studentId,
              'last_position_seconds':
                  lastPositionSeconds < 0 ? 0 : lastPositionSeconds,
              'completed': completed,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
            onConflict: 'lesson_id,student_id',
          )
          .select()
          .single();

      return LessonProgress.fromJson(upserted);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  Future<void> _checkCreatorStudentLimitIfAccessible(String creatorId) async {
    try {
      final creatorProfile = await _client
          .from(_profilesTable)
          .select('plan')
          .eq('id', creatorId)
          .maybeSingle();

      if (creatorProfile == null) return;

      final creatorPlan = SubscriptionPlan.fromString(
        (creatorProfile['plan'] as String?) ?? 'free',
      );

      final creatorCourses = await _client
          .from(_coursesTable)
          .select('id')
          .eq('creator_id', creatorId);

      final creatorCourseIds = (creatorCourses as List<dynamic>)
          .map((row) => (row as Map<String, dynamic>)['id'] as String)
          .toList(growable: false);

      if (creatorCourseIds.isEmpty) return;

      final creatorEnrollments = await _client
          .from(_enrollmentsTable)
          .select('id')
          .inFilter('course_id', creatorCourseIds);

      PlanQuotaValidator.validateStudentEnrollment(
        creatorPlan: creatorPlan,
        currentStudentCount: (creatorEnrollments as List<dynamic>).length,
      );
    } on QuotaExceededException {
      rethrow;
    } catch (_) {
      // RLS intentionally hides other students' enrollments from student sessions;
      // server-side enforcement can be layered via RPC/Edge Function in Phase 3.
    }
  }
}
