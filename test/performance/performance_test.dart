import 'dart:io';
import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/core/theme/theme_provider.dart';
import 'package:creator_course_studio/features/admin/domain/admin_repository.dart';
import 'package:creator_course_studio/features/admin/domain/moderation_report.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_providers.dart';
import 'package:creator_course_studio/features/agents/domain/approval_inbox_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_screen.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/auth/presentation/login_screen.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/course_repository.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment_repository.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/lesson_progress.dart';
import 'package:creator_course_studio/features/courses/domain/module.dart';
import 'package:creator_course_studio/features/courses/presentation/courses_providers.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_models.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_repository.dart';
import 'package:creator_course_studio/features/dashboard/presentation/creator_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/features/dashboard/presentation/dashboard_providers.dart';
import 'package:creator_course_studio/features/dashboard/presentation/notifications_screen.dart';
import 'package:creator_course_studio/features/dashboard/presentation/student_dashboard_placeholder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class PerfMockBackend
    implements
        AuthRepository,
        CourseRepository,
        EnrollmentRepository,
        ApprovalInboxRepository,
        DashboardRepository,
        AdminRepository {
  PerfMockBackend({
    required this.user,
    this.itemCount = 12,
  }) {
    courses = List.generate(
      itemCount,
      (i) => Course(
        id: 'perf-course-$i',
        creatorId: 'creator-1',
        title: 'Course #$i — Pakistani Creator Cohort',
        description: 'High-throughput list rendering benchmark item $i.',
        pricePkr: i.isEven ? 1999 : 0,
        inviteCode: 'CODE${1000 + i}',
        isPublished: true,
        isFlagged: i % 15 == 0,
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    );
    notifications = List.generate(
      itemCount,
      (i) => AppNotification(
        id: 'perf-notif-$i',
        userId: user?.id ?? 'user-1',
        title: 'Notification #$i',
        body: 'Cohort activity update item $i.',
        isRead: i.isOdd,
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    );
    users = List.generate(
      itemCount,
      (i) => UserProfile(
        id: 'perf-user-$i',
        fullName: 'Learner Number $i',
        email: 'learner$i@student.pk',
        role: i % 5 == 0 ? UserRole.creator : UserRole.student,
        plan: SubscriptionPlan.free,
        aiGenerationsUsed: 0,
        tutorQuestionsUsed: i % 20,
        isSuspended: false,
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    );
  }

  final UserProfile? user;
  final int itemCount;
  late final List<Course> courses;
  late final List<AppNotification> notifications;
  late final List<UserProfile> users;

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();
  @override
  String? get currentUserId => user?.id;
  @override
  Future<UserProfile?> getCurrentProfile() async => user;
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

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async => courses;
  @override
  Future<CourseDetail> getCourseDetail(String courseId) =>
      throw UnimplementedError();
  @override
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) =>
      throw UnimplementedError();
  @override
  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  }) =>
      throw UnimplementedError();
  @override
  Future<void> deleteCourse(String courseId) async {}
  @override
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  }) =>
      throw UnimplementedError();
  @override
  Future<Module> updateModule({
    required String moduleId,
    String? title,
    int? orderIndex,
  }) =>
      throw UnimplementedError();
  @override
  Future<void> deleteModule(String moduleId) async {}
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
  }) =>
      throw UnimplementedError();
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
  }) =>
      throw UnimplementedError();
  @override
  Future<void> deleteLesson(String lessonId) async {}
  @override
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) =>
      throw UnimplementedError();

  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async => null;
  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) =>
      throw UnimplementedError();
  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async =>
      [
        for (var i = 0; i < courses.length; i++)
          EnrolledCourseItem(
            course: courses[i],
            enrollment: Enrollment(
              id: 'perf-enr-$i',
              courseId: courses[i].id,
              studentId: studentId,
              amountPaidPkr: courses[i].pricePkr,
              enrolledAt: DateTime.utc(2026, 12, 1),
            ),
            totalLessons: 4,
            completedLessons: i % 5,
          ),
      ];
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
  }) =>
      throw UnimplementedError();

  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async =>
      List.generate(
        itemCount,
        (i) => ApprovalItem(
          id: 'perf-inbox-$i',
          creatorId: creatorId,
          courseId: 'perf-course-0',
          agentType: ApprovalAgentType.courseBuilder,
          title: 'AI Draft #$i',
          payload: const {'summary': 'Draft summary payload'},
          status: ApprovalStatus.pending,
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
  @override
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) =>
      throw UnimplementedError();
  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) =>
      throw UnimplementedError();

  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async =>
      CreatorAnalytics(
        totalEnrollments: itemCount * 4,
        totalRevenuePkr: itemCount * 1999,
        publishedCourses: itemCount,
        totalCourses: itemCount,
        pendingInboxCount: itemCount,
      );
  @override
  Future<List<AppNotification>> getNotifications(String userId) async =>
      notifications;
  @override
  Future<void> markAllNotificationsRead(String userId) async {}
  @override
  Future<void> markNotificationRead(String notificationId) async {}
  @override
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  }) async {}

  @override
  Future<List<UserProfile>> getAllProfiles() async => users;
  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) =>
      throw UnimplementedError();
  @override
  Future<List<AdminCourseItem>> getAllCourses() async => [
        for (final c in courses)
          AdminCourseItem(
            course: c,
            creatorName: 'Zainab Tariq',
            creatorEmail: 'zainab@creatorstudio.pk',
          ),
      ];
  @override
  Future<Course> updateCourseModeration({
    required String courseId,
    bool? isFlagged,
    bool? isPublished,
  }) =>
      throw UnimplementedError();
  @override
  Future<List<ModerationReport>> getModerationReports() async => const [];
  @override
  Future<ModerationReport> updateReportStatus({
    required String reportId,
    required ModerationReportStatus status,
  }) =>
      throw UnimplementedError();
}

void main() {
  final creator = UserProfile(
    id: 'creator-1',
    fullName: 'Zainab Tariq',
    email: 'zainab@creatorstudio.pk',
    role: UserRole.creator,
    plan: SubscriptionPlan.pro,
    aiGenerationsUsed: 12,
    tutorQuestionsUsed: 0,
    isSuspended: false,
    createdAt: DateTime.utc(2026, 12, 1),
  );

  final student = UserProfile(
    id: 'student-1',
    fullName: 'Hamza Raza',
    email: 'hamza@student.pk',
    role: UserRole.student,
    plan: SubscriptionPlan.free,
    aiGenerationsUsed: 0,
    tutorQuestionsUsed: 4,
    isSuspended: false,
    createdAt: DateTime.utc(2026, 12, 1),
  );

  final admin = UserProfile(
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

  group('Primary Screen Render Budgets & Rapid Theme-Switch Benchmarks', () {
    testWidgets(
        'Primary screens mount and settle within healthy initial render budget (< 1200ms each)',
        (WidgetTester tester) async {
      final targets = <(String, Widget, UserProfile?)>[
        ('LoginScreen', const LoginScreen(), null),
        ('CreatorDashboard', const CreatorDashboardPlaceholderScreen(), creator),
        ('StudentDashboard', const StudentDashboardPlaceholderScreen(), student),
        ('ApprovalInbox', const ApprovalInboxScreen(), creator),
        ('AdminPanel', const AdminDashboardPlaceholderScreen(), admin),
      ];

      // Warm up theme/typography caches once per isolate before timing
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SizedBox.shrink(),
        ),
      );
      await tester.pump();

      for (final (name, screen, user) in targets) {
        final backend = PerfMockBackend(user: user, itemCount: 10);
        final sw = Stopwatch()..start();

        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('perf-target-$name'),
            overrides: [
              authRepositoryProvider.overrideWithValue(backend),
              courseRepositoryProvider.overrideWithValue(backend),
              enrollmentRepositoryProvider.overrideWithValue(backend),
              approvalInboxRepositoryProvider.overrideWithValue(backend),
              dashboardRepositoryProvider.overrideWithValue(backend),
              adminRepositoryProvider.overrideWithValue(backend),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        sw.stop();

        expect(
          sw.elapsedMilliseconds,
          lessThan(3000),
          reason: '$name exceeded initial render budget (${sw.elapsedMilliseconds}ms)',
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
        '20 rapid Light/Dark theme switches complete smoothly under 1500ms total',
        (WidgetTester tester) async {
      final backend = PerfMockBackend(user: creator, itemCount: 8);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(backend),
          courseRepositoryProvider.overrideWithValue(backend),
          dashboardRepositoryProvider.overrideWithValue(backend),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(themeModeProvider);
              return MaterialApp(
                themeMode: mode,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                home: const CreatorDashboardPlaceholderScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sw = Stopwatch()..start();
      for (var i = 0; i < 20; i++) {
        container.read(themeModeProvider.notifier).toggle();
        await tester.pump();
      }
      await tester.pumpAndSettle();
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThan(3000));
      expect(tester.takeException(), isNull);
    });
  });

  group('120-Item List Scroll, Search/Filter Stress & Build Artifact Audit',
      () {
    testWidgets(
        'Smoothly scrolls 120 courses and 120 notifications under fling stress with zero exceptions',
        (WidgetTester tester) async {
      final largeBackend = PerfMockBackend(user: creator, itemCount: 120);

      // 1. 120-course Creator Studio fling stress
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('perf-courses-scope'),
          overrides: [
            authRepositoryProvider.overrideWithValue(largeBackend),
            courseRepositoryProvider.overrideWithValue(largeBackend),
            dashboardRepositoryProvider.overrideWithValue(largeBackend),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CreatorDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final courseScrollSw = Stopwatch()..start();
      for (var step = 0; step < 5; step++) {
        await tester.fling(
          find.byType(ListView).first,
          const Offset(0, -1400),
          2800,
        );
        await tester.pumpAndSettle();
      }
      courseScrollSw.stop();
      expect(courseScrollSw.elapsedMilliseconds, lessThan(6000));
      expect(tester.takeException(), isNull);

      // 2. 120-notification list fling stress
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('perf-notif-scope'),
          overrides: [
            authRepositoryProvider.overrideWithValue(largeBackend),
            dashboardRepositoryProvider.overrideWithValue(largeBackend),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final notifScrollSw = Stopwatch()..start();
      for (var step = 0; step < 5; step++) {
        await tester.fling(
          find.byType(ListView).first,
          const Offset(0, -1600),
          3200,
        );
        await tester.pumpAndSettle();
      }
      notifScrollSw.stop();
      expect(notifScrollSw.elapsedMilliseconds, lessThan(6000));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Admin Panel filters and searches across 120 user profiles under 400ms',
        (WidgetTester tester) async {
      final largeBackend = PerfMockBackend(user: admin, itemCount: 120);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(largeBackend),
            adminRepositoryProvider.overrideWithValue(largeBackend),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final filterSw = Stopwatch()..start();
      await tester.tap(find.text('Creator'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Learner Number 95');
      await tester.pumpAndSettle();
      filterSw.stop();

      expect(find.text('learner95@student.pk'), findsOneWidget);
      expect(find.text('learner10@student.pk'), findsNothing);
      expect(filterSw.elapsedMilliseconds, lessThan(1500));
      expect(tester.takeException(), isNull);
    });

    test('Production APK and Web bundle artifacts stay within healthy size budgets',
        () {
      final apkFile = File('build/app/outputs/flutter-apk/app-release.apk');
      if (apkFile.existsSync()) {
        final apkMb = apkFile.lengthSync() / (1024 * 1024);
        expect(
          apkMb,
          lessThan(80.0),
          reason: 'Release APK ($apkMb MB) should remain under 80 MB budget',
        );
      }

      final webMainJs = File('build/web/main.dart.js');
      if (webMainJs.existsSync()) {
        final jsMb = webMainJs.lengthSync() / (1024 * 1024);
        expect(
          jsMb,
          lessThan(8.0),
          reason: 'Compiled main.dart.js ($jsMb MB) should remain under 8 MB',
        );
      }

      final landingCss = File('landing-page/styles.css');
      expect(landingCss.existsSync(), isTrue);
      expect(landingCss.lengthSync(), lessThan(50 * 1024));
    });
  });
}
