import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/features/admin/domain/admin_repository.dart';
import 'package:creator_course_studio/features/admin/domain/moderation_report.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _AdminAuthRepo implements AuthRepository {
  static final UserProfile admin = UserProfile(
    id: 'admin-1',
    fullName: 'Bilal Ahmed',
    email: 'admin@creatorstudio.pk',
    role: UserRole.admin,
    plan: SubscriptionPlan.pro,
    aiGenerationsUsed: 0,
    tutorQuestionsUsed: 0,
    isSuspended: false,
    createdAt: DateTime.utc(2026, 12, 1),
  );

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => admin.id;

  @override
  Future<UserProfile?> getCurrentProfile() async => admin;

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

class _AdminModerationRepo implements AdminRepository {
  final List<UserProfile> users = [
    _AdminAuthRepo.admin,
    UserProfile(
      id: 'creator-2',
      fullName: 'Usman Ali',
      email: 'usman@creatorstudio.pk',
      role: UserRole.creator,
      plan: SubscriptionPlan.pro,
      aiGenerationsUsed: 4,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 5),
    ),
  ];

  final List<AdminCourseItem> courses = [
    AdminCourseItem(
      course: Course(
        id: 'course-reels',
        creatorId: 'creator-2',
        title: 'Short-Form Video & Reels Monetization',
        description: 'Hooks & cohort funnels.',
        pricePkr: 0,
        inviteCode: 'REELS26',
        isPublished: true,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 10),
      ),
      creatorName: 'Usman Ali',
      creatorEmail: 'usman@creatorstudio.pk',
    ),
  ];

  final List<ModerationReport> reports = [
    ModerationReport(
      id: 'rep-101',
      reporterId: 'student-2',
      courseId: 'course-reels',
      reason: 'Check external link in Lesson 2 description.',
      status: ModerationReportStatus.open,
      createdAt: DateTime.utc(2026, 12, 26),
      courseTitle: 'Short-Form Video & Reels Monetization',
      reporterName: 'Ayesha Siddiqui',
    ),
  ];

  @override
  Future<List<UserProfile>> getAllProfiles() async => List.of(users);

  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) async {
    final idx = users.indexWhere((u) => u.id == userId);
    final updated = users[idx].copyWith(isSuspended: isSuspended);
    users[idx] = updated;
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
    final idx = courses.indexWhere((c) => c.course.id == courseId);
    final updated = courses[idx].course.copyWith(
          isFlagged: isFlagged,
          isPublished: isPublished,
        );
    courses[idx] = courses[idx].copyWith(course: updated);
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
    final idx = reports.indexWhere((r) => r.id == reportId);
    final updated = reports[idx].copyWith(status: status);
    reports[idx] = updated;
    return updated;
  }
}

void main() {
  testWidgets(
      'Admin workflow: switches across Users, Courses, and Reports tabs and executes moderation actions',
      (WidgetTester tester) async {
    final adminRepo = _AdminModerationRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_AdminAuthRepo()),
          adminRepositoryProvider.overrideWithValue(adminRepo),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin Moderation'), findsOneWidget);
    expect(find.text('Usman Ali'), findsOneWidget);

    // 1. Users tab: suspend Usman Ali
    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(2));
    await tester.tap(switches.last);
    await tester.pumpAndSettle();
    expect(find.text('SUSPENDED'), findsOneWidget);

    // 2. Courses tab: flag and unpublish REELS26
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();

    expect(
      find.text('Short-Form Video & Reels Monetization'),
      findsOneWidget,
    );
    await tester.tap(find.text('Flag'));
    await tester.pumpAndSettle();
    expect(find.text('Flagged'), findsOneWidget);

    await tester.tap(find.text('Unpublish'));
    await tester.pumpAndSettle();
    expect(find.text('Unpublished'), findsOneWidget);

    // 3. Reports tab: resolve open report
    await tester.tap(find.text('Reports (1)'));
    await tester.pumpAndSettle();

    expect(
      find.text('Check external link in Lesson 2 description.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Resolve'));
    await tester.pumpAndSettle();

    expect(find.text('No open moderation reports!'), findsOneWidget);

    await tester.tap(find.text('All Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Resolved'), findsOneWidget);
  });
}
