import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_course_repository.dart';
import '../data/supabase_enrollment_repository.dart';
import '../domain/course.dart';
import '../domain/course_aggregates.dart';
import '../domain/course_repository.dart';
import '../domain/enrollment.dart';
import '../domain/enrollment_repository.dart';
import '../domain/lesson.dart';
import '../domain/lesson_progress.dart';
import '../domain/module.dart';

/// Safe fallback repository when `--dart-define` Supabase values are absent
/// (e.g. widget tests or offline preview).
class _UnconfiguredCourseRepository implements CourseRepository {
  const _UnconfiguredCourseRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async => const [];

  @override
  Future<CourseDetail> getCourseDetail(String courseId) async =>
      throw _configError;

  @override
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) async =>
      throw _configError;

  @override
  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  }) async =>
      throw _configError;

  @override
  Future<void> deleteCourse(String courseId) async => throw _configError;

  @override
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  }) async =>
      throw _configError;

  @override
  Future<Module> updateModule({
    required String moduleId,
    String? title,
    int? orderIndex,
  }) async =>
      throw _configError;

  @override
  Future<void> deleteModule(String moduleId) async => throw _configError;

  @override
  Future<Lesson> createLesson({
    required String moduleId,
    required String title,
    String? videoUrl,
    int durationSeconds = 0,
    String? transcript,
    String? summary,
    bool isPublished = true,
    required int orderIndex,
  }) async =>
      throw _configError;

  @override
  Future<Lesson> updateLesson({
    required String lessonId,
    String? title,
    String? videoUrl,
    bool clearVideoUrl = false,
    int? durationSeconds,
    String? transcript,
    String? summary,
    bool? isPublished,
    int? orderIndex,
  }) async =>
      throw _configError;

  @override
  Future<void> deleteLesson(String lessonId) async => throw _configError;

  @override
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) async =>
      throw _configError;
}

class _UnconfiguredEnrollmentRepository implements EnrollmentRepository {
  const _UnconfiguredEnrollmentRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async =>
      throw _configError;

  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) async =>
      throw _configError;

  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async =>
      const [];

  @override
  Future<Map<String, LessonProgress>> getCourseLessonProgress({
    required String courseId,
    required String studentId,
  }) async =>
      const {};

  @override
  Future<LessonProgress> upsertLessonProgress({
    required String lessonId,
    required String studentId,
    required int lastPositionSeconds,
    required bool completed,
  }) async =>
      throw _configError;
}

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredCourseRepository();
  }
  return SupabaseCourseRepository(ref.watch(supabaseClientProvider));
});

final enrollmentRepositoryProvider = Provider<EnrollmentRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredEnrollmentRepository();
  }
  return SupabaseEnrollmentRepository(ref.watch(supabaseClientProvider));
});

/// Manages the signed-in Creator's list of courses.
final creatorCoursesProvider =
    AsyncNotifierProvider<CreatorCoursesController, List<Course>>(
  CreatorCoursesController.new,
);

class CreatorCoursesController extends AsyncNotifier<List<Course>> {
  CourseRepository get _repo => ref.read(courseRepositoryProvider);

  @override
  Future<List<Course>> build() async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const [];
    return ref.watch(courseRepositoryProvider).getCreatorCourses(profile.id);
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getCreatorCourses(profile.id));
  }

  Future<Course> createCourse({
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) {
      throw const AppAuthException('Please sign in to create a course.');
    }

    final created = await _repo.createCourse(
      creatorId: profile.id,
      title: title,
      description: description,
      pricePkr: pricePkr,
      thumbnailUrl: thumbnailUrl,
      isPublished: isPublished,
    );

    final current = state.valueOrNull ?? const <Course>[];
    state = AsyncData([created, ...current]);
    return created;
  }

  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  }) async {
    final updated = await _repo.updateCourse(
      courseId: courseId,
      title: title,
      description: description,
      pricePkr: pricePkr,
      thumbnailUrl: thumbnailUrl,
      clearThumbnailUrl: clearThumbnailUrl,
      isPublished: isPublished,
    );

    final current = state.valueOrNull ?? const <Course>[];
    state = AsyncData([
      for (final course in current)
        if (course.id == courseId) updated else course,
    ]);
    ref.invalidate(courseDetailProvider(courseId));
    return updated;
  }

  Future<Course> togglePublish(Course course) {
    return updateCourse(
      courseId: course.id,
      isPublished: !course.isPublished,
    );
  }

  Future<void> deleteCourse(String courseId) async {
    await _repo.deleteCourse(courseId);
    final current = state.valueOrNull ?? const <Course>[];
    state = AsyncData(
      current.where((course) => course.id != courseId).toList(growable: false),
    );
    ref.invalidate(courseDetailProvider(courseId));
  }

  Future<String> uploadMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) {
    return _repo.uploadCourseMedia(
      folder: folder,
      fileName: fileName,
      bytes: bytes,
      contentType: contentType,
    );
  }
}

/// Manages a single course's modules and lessons (used in Course Builder & Player).
final courseDetailProvider = AsyncNotifierProvider.family<
    CourseDetailController, CourseDetail, String>(
  CourseDetailController.new,
);

class CourseDetailController extends FamilyAsyncNotifier<CourseDetail, String> {
  CourseRepository get _repo => ref.read(courseRepositoryProvider);

  @override
  Future<CourseDetail> build(String arg) async {
    return ref.watch(courseRepositoryProvider).getCourseDetail(arg);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getCourseDetail(arg));
  }

  Future<Module> addModule({required String title}) async {
    final detail = state.valueOrNull;
    final nextOrder = detail == null ? 1 : detail.modules.length + 1;
    final created = await _repo.createModule(
      courseId: arg,
      title: title,
      orderIndex: nextOrder,
    );
    await refresh();
    return created;
  }

  Future<Module> renameModule({
    required String moduleId,
    required String title,
  }) async {
    final updated = await _repo.updateModule(moduleId: moduleId, title: title);
    await refresh();
    return updated;
  }

  Future<void> deleteModule(String moduleId) async {
    await _repo.deleteModule(moduleId);
    await refresh();
  }

  Future<Lesson> addLesson({
    required String moduleId,
    required String title,
    String? videoUrl,
    int durationSeconds = 0,
    String? transcript,
    String? summary,
    bool isPublished = true,
  }) async {
    final detail = state.valueOrNull;
    var nextOrder = 1;
    if (detail != null) {
      for (final entry in detail.modules) {
        if (entry.module.id == moduleId) {
          nextOrder = entry.lessons.length + 1;
          break;
        }
      }
    }

    final created = await _repo.createLesson(
      moduleId: moduleId,
      title: title,
      videoUrl: videoUrl,
      durationSeconds: durationSeconds,
      transcript: transcript,
      summary: summary,
      isPublished: isPublished,
      orderIndex: nextOrder,
    );
    await refresh();
    return created;
  }

  Future<Lesson> updateLesson({
    required String lessonId,
    String? title,
    String? videoUrl,
    bool clearVideoUrl = false,
    int? durationSeconds,
    String? transcript,
    String? summary,
    bool? isPublished,
  }) async {
    final updated = await _repo.updateLesson(
      lessonId: lessonId,
      title: title,
      videoUrl: videoUrl,
      clearVideoUrl: clearVideoUrl,
      durationSeconds: durationSeconds,
      transcript: transcript,
      summary: summary,
      isPublished: isPublished,
    );
    await refresh();
    return updated;
  }

  Future<void> deleteLesson(String lessonId) async {
    await _repo.deleteLesson(lessonId);
    await refresh();
  }

  Future<String> uploadMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) {
    return _repo.uploadCourseMedia(
      folder: folder,
      fileName: fileName,
      bytes: bytes,
      contentType: contentType,
    );
  }
}

/// Manages the signed-in Student's enrolled courses and invite-code enrollment.
final studentEnrolledCoursesProvider = AsyncNotifierProvider<
    StudentEnrolledCoursesController, List<EnrolledCourseItem>>(
  StudentEnrolledCoursesController.new,
);

class StudentEnrolledCoursesController
    extends AsyncNotifier<List<EnrolledCourseItem>> {
  EnrollmentRepository get _repo => ref.read(enrollmentRepositoryProvider);

  @override
  Future<List<EnrolledCourseItem>> build() async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const [];
    return ref
        .watch(enrollmentRepositoryProvider)
        .getStudentEnrolledCourses(profile.id);
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.getStudentEnrolledCourses(profile.id),
    );
  }

  Future<Course?> lookupCourseByCode(String inviteCode) {
    return _repo.findCourseByInviteCode(inviteCode);
  }

  Future<Enrollment> enrollInCourse({
    required Course course,
    required int amountPaidPkr,
  }) async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) {
      throw const AppAuthException('Please sign in to enroll in a course.');
    }

    final enrollment = await _repo.enrollInCourse(
      course: course,
      studentId: profile.id,
      amountPaidPkr: amountPaidPkr,
    );
    await refresh();
    return enrollment;
  }
}

/// Tracks and persists a student's [LessonProgress] for all lessons in a course.
final courseLessonProgressProvider = AsyncNotifierProvider.family<
    CourseLessonProgressController, Map<String, LessonProgress>, String>(
  CourseLessonProgressController.new,
);

class CourseLessonProgressController
    extends FamilyAsyncNotifier<Map<String, LessonProgress>, String> {
  EnrollmentRepository get _repo => ref.read(enrollmentRepositoryProvider);

  @override
  Future<Map<String, LessonProgress>> build(String arg) async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const {};
    return ref.watch(enrollmentRepositoryProvider).getCourseLessonProgress(
          courseId: arg,
          studentId: profile.id,
        );
  }

  Future<LessonProgress?> saveProgress({
    required String lessonId,
    required int lastPositionSeconds,
    required bool completed,
  }) async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return null;

    final previous = state.valueOrNull?[lessonId];
    final saved = await _repo.upsertLessonProgress(
      lessonId: lessonId,
      studentId: profile.id,
      lastPositionSeconds: lastPositionSeconds,
      completed: completed,
    );

    final updatedMap = Map<String, LessonProgress>.from(
      state.valueOrNull ?? const <String, LessonProgress>{},
    );
    updatedMap[lessonId] = saved;
    state = AsyncData(updatedMap);

    if (previous?.completed != saved.completed) {
      ref.invalidate(studentEnrolledCoursesProvider);
    }

    return saved;
  }
}
