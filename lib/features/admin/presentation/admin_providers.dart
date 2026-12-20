import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/domain/course.dart';
import '../data/supabase_admin_repository.dart';
import '../domain/admin_repository.dart';
import '../domain/moderation_report.dart';

class _UnconfiguredAdminRepository implements AdminRepository {
  const _UnconfiguredAdminRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<List<UserProfile>> getAllProfiles() async => const [];

  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) async =>
      throw _configError;

  @override
  Future<List<AdminCourseItem>> getAllCourses() async => const [];

  @override
  Future<Course> updateCourseModeration({
    required String courseId,
    bool? isFlagged,
    bool? isPublished,
  }) async =>
      throw _configError;

  @override
  Future<void> deleteCourse(String courseId) async => throw _configError;

  @override
  Future<List<ModerationReport>> getModerationReports() async => const [];

  @override
  Future<ModerationReport> updateReportStatus({
    required String reportId,
    required ModerationReportStatus status,
  }) async =>
      throw _configError;
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredAdminRepository();
  }
  return SupabaseAdminRepository(ref.watch(supabaseClientProvider));
});

/// Admin Users tab controller (`profiles` listing + suspend/unsuspend).
final adminUsersProvider =
    AsyncNotifierProvider<AdminUsersController, List<UserProfile>>(
  AdminUsersController.new,
);

class AdminUsersController extends AsyncNotifier<List<UserProfile>> {
  AdminRepository get _repo => ref.read(adminRepositoryProvider);

  @override
  Future<List<UserProfile>> build() async {
    return ref.watch(adminRepositoryProvider).getAllProfiles();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getAllProfiles());
  }

  Future<UserProfile> toggleSuspended(UserProfile user) async {
    final currentAdminId = ref.read(authControllerProvider).valueOrNull?.id;
    if (currentAdminId != null && user.id == currentAdminId) {
      throw const AppException(
        'You cannot suspend your own active administrator account.',
        code: 'cannot_suspend_self',
      );
    }

    final updated = await _repo.setUserSuspended(
      userId: user.id,
      isSuspended: !user.isSuspended,
    );

    final current = state.valueOrNull ?? const <UserProfile>[];
    state = AsyncData([
      for (final existing in current)
        if (existing.id == updated.id) updated else existing,
    ]);
    return updated;
  }
}

/// Admin Courses tab controller (flag/unflag, publish/unpublish, delete).
final adminCoursesProvider =
    AsyncNotifierProvider<AdminCoursesController, List<AdminCourseItem>>(
  AdminCoursesController.new,
);

class AdminCoursesController extends AsyncNotifier<List<AdminCourseItem>> {
  AdminRepository get _repo => ref.read(adminRepositoryProvider);

  @override
  Future<List<AdminCourseItem>> build() async {
    return ref.watch(adminRepositoryProvider).getAllCourses();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getAllCourses());
  }

  Future<Course> toggleFlagged(AdminCourseItem item) async {
    final nextFlagged = !item.course.isFlagged;
    final updated = await _repo.updateCourseModeration(
      courseId: item.course.id,
      isFlagged: nextFlagged,
    );

    final current = state.valueOrNull ?? const <AdminCourseItem>[];
    state = AsyncData([
      for (final existing in current)
        if (existing.course.id == updated.id)
          existing.copyWith(course: updated)
        else
          existing,
    ]);
    return updated;
  }

  Future<Course> togglePublished(AdminCourseItem item) async {
    final updated = await _repo.updateCourseModeration(
      courseId: item.course.id,
      isPublished: !item.course.isPublished,
    );

    final current = state.valueOrNull ?? const <AdminCourseItem>[];
    state = AsyncData([
      for (final existing in current)
        if (existing.course.id == updated.id)
          existing.copyWith(course: updated)
        else
          existing,
    ]);
    return updated;
  }

  Future<void> deleteCourse(String courseId) async {
    await _repo.deleteCourse(courseId);
    final current = state.valueOrNull ?? const <AdminCourseItem>[];
    state = AsyncData(
      current.where((item) => item.course.id != courseId).toList(growable: false),
    );
  }
}

/// Admin Reports tab controller (resolve / dismiss moderation reports).
final adminReportsProvider =
    AsyncNotifierProvider<AdminReportsController, List<ModerationReport>>(
  AdminReportsController.new,
);

class AdminReportsController extends AsyncNotifier<List<ModerationReport>> {
  AdminRepository get _repo => ref.read(adminRepositoryProvider);

  @override
  Future<List<ModerationReport>> build() async {
    return ref.watch(adminRepositoryProvider).getModerationReports();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getModerationReports());
  }

  Future<ModerationReport> updateStatus({
    required ModerationReport report,
    required ModerationReportStatus targetStatus,
  }) async {
    final updated = await _repo.updateReportStatus(
      reportId: report.id,
      status: targetStatus,
    );

    final enriched = updated.copyWith(
      courseTitle: report.courseTitle,
      reporterName: report.reporterName,
    );

    final current = state.valueOrNull ?? const <ModerationReport>[];
    state = AsyncData([
      for (final existing in current)
        if (existing.id == enriched.id) enriched else existing,
    ]);
    return enriched;
  }
}
