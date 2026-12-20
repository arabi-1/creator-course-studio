import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/features/admin/domain/admin_repository.dart';
import 'package:creator_course_studio/features/admin/domain/moderation_report.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdminAuthRepo implements AuthRepository {
  _FakeAdminAuthRepo(this._admin);
  final UserProfile _admin;

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => _admin.id;

  @override
  Future<UserProfile?> getCurrentProfile() async => _admin;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _FakeAdminRepository implements AdminRepository {
  _FakeAdminRepository({
    required this.users,
    required this.courses,
    required this.reports,
  });

  List<UserProfile> users;
  List<AdminCourseItem> courses;
  List<ModerationReport> reports;

  @override
  Future<List<UserProfile>> getAllProfiles() async => List.of(users);

  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) async {
    final index = users.indexWhere((u) => u.id == userId);
    final updated = users[index].copyWith(isSuspended: isSuspended);
    users[index] = updated;
    return updated;
  }

  @override
  Future<List<AdminCourseItem>> getAllCourses() async => List.of(courses);

  @override
  Future<Course> updateCourseModeration({
    required String courseId,
    bool? isFlagged,
    bool? isPublished,
  }) async {
    final index = courses.indexWhere((c) => c.course.id == courseId);
    final updated = courses[index].course.copyWith(
          isFlagged: isFlagged,
          isPublished: isPublished,
        );
    courses[index] = courses[index].copyWith(course: updated);
    return updated;
  }

  @override
  Future<void> deleteCourse(String courseId) async {
    courses.removeWhere((c) => c.course.id == courseId);
  }

  @override
  Future<List<ModerationReport>> getModerationReports() async =>
      List.of(reports);

  @override
  Future<ModerationReport> updateReportStatus({
    required String reportId,
    required ModerationReportStatus status,
  }) async {
    final index = reports.indexWhere((r) => r.id == reportId);
    final updated = reports[index].copyWith(status: status);
    reports[index] = updated;
    return updated;
  }
}

void main() {
  group('ModerationReport serialization & status', () {
    test('fromJson -> toJson -> copyWith round-trip', () {
      final raw = {
        'id': 'rep-1',
        'reporter_id': 'student-1',
        'course_id': 'course-1',
        'reason': 'Misleading pricing claim',
        'status': 'open',
        'created_at': '2026-12-20T10:00:00.000Z',
      };

      final report = ModerationReport.fromJson(raw);
      expect(report.isOpen, isTrue);
      expect(report.status.isClosed, isFalse);
      expect(ModerationReport.fromJson(report.toJson()), report);

      final resolved = report.copyWith(
        status: ModerationReportStatus.resolved,
        courseTitle: 'Freelancing & AI',
      );
      expect(resolved.isOpen, isFalse);
      expect(resolved.status.isClosed, isTrue);
      expect(resolved.courseTitle, 'Freelancing & AI');
    });
  });

  group('Admin controllers state transitions', () {
    final adminUser = UserProfile(
      id: 'admin-1',
      fullName: 'Bilal Ahmed',
      email: 'admin@creatorstudio.pk',
      role: UserRole.admin,
      plan: SubscriptionPlan.pro,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 1, 1),
    );

    final creatorUser = UserProfile(
      id: 'creator-1',
      fullName: 'Zainab Tariq',
      email: 'zainab@creatorstudio.pk',
      role: UserRole.creator,
      plan: SubscriptionPlan.creator,
      aiGenerationsUsed: 2,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 1, 2),
    );

    final sampleCourse = Course(
      id: 'course-1',
      creatorId: 'creator-1',
      title: 'Freelancing & AI Workflows in Pakistan',
      description: 'Sample description',
      pricePkr: 2499,
      inviteCode: 'PKAI2026',
      isPublished: true,
      isFlagged: false,
      createdAt: DateTime.utc(2026, 1, 3),
    );

    final sampleReport = ModerationReport(
      id: 'rep-1',
      reporterId: 'student-1',
      courseId: 'course-1',
      reason: 'Broken video link',
      status: ModerationReportStatus.open,
      createdAt: DateTime.utc(2026, 12, 20),
      courseTitle: 'Freelancing & AI Workflows in Pakistan',
      reporterName: 'Hamza Raza',
    );

    ProviderContainer createContainer(_FakeAdminRepository fakeRepo) {
      return ProviderContainer(
        overrides: [
          authRepositoryProvider
              .overrideWithValue(_FakeAdminAuthRepo(adminUser)),
          adminRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
    }

    test('AdminUsersController suspends target user and blocks self-suspension',
        () async {
      final repo = _FakeAdminRepository(
        users: [adminUser, creatorUser],
        courses: const [],
        reports: const [],
      );
      final container = createContainer(repo);
      addTearDown(container.dispose);

      await container.read(authControllerProvider.future);
      final initial = await container.read(adminUsersProvider.future);
      expect(initial.length, 2);

      // Cannot suspend self
      await expectLater(
        () => container
            .read(adminUsersProvider.notifier)
            .toggleSuspended(adminUser),
        throwsA(isA<AppException>()),
      );

      // Can suspend another user
      final updated = await container
          .read(adminUsersProvider.notifier)
          .toggleSuspended(creatorUser);
      expect(updated.isSuspended, isTrue);
      expect(
        container
            .read(adminUsersProvider)
            .valueOrNull
            ?.firstWhere((u) => u.id == 'creator-1')
            .isSuspended,
        isTrue,
      );
    });

    test('AdminCoursesController flags, unpublishes, and deletes courses',
        () async {
      final courseItem = AdminCourseItem(
        course: sampleCourse,
        creatorName: 'Zainab Tariq',
        creatorEmail: 'zainab@creatorstudio.pk',
      );
      final repo = _FakeAdminRepository(
        users: [adminUser],
        courses: [courseItem],
        reports: const [],
      );
      final container = createContainer(repo);
      addTearDown(container.dispose);

      await container.read(adminCoursesProvider.future);

      final flagged = await container
          .read(adminCoursesProvider.notifier)
          .toggleFlagged(courseItem);
      expect(flagged.isFlagged, isTrue);

      final unpublished = await container
          .read(adminCoursesProvider.notifier)
          .togglePublished(courseItem.copyWith(course: flagged));
      expect(unpublished.isPublished, isFalse);

      await container
          .read(adminCoursesProvider.notifier)
          .deleteCourse(sampleCourse.id);
      expect(container.read(adminCoursesProvider).valueOrNull, isEmpty);
    });

    test('AdminReportsController resolves open moderation reports', () async {
      final repo = _FakeAdminRepository(
        users: [adminUser],
        courses: const [],
        reports: [sampleReport],
      );
      final container = createContainer(repo);
      addTearDown(container.dispose);

      await container.read(adminReportsProvider.future);

      final resolved = await container
          .read(adminReportsProvider.notifier)
          .updateStatus(
            report: sampleReport,
            targetStatus: ModerationReportStatus.resolved,
          );
      expect(resolved.status, ModerationReportStatus.resolved);
      expect(resolved.courseTitle, 'Freelancing & AI Workflows in Pakistan');
      expect(resolved.reporterName, 'Hamza Raza');
    });
  });
}
