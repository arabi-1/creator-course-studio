import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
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
import 'package:supabase_flutter/supabase_flutter.dart';

class _StubUserAuth implements AuthRepository {
  _StubUserAuth(this._user);
  final UserProfile _user;

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();
  @override
  String? get currentUserId => _user.id;
  @override
  Future<UserProfile?> getCurrentProfile() async => _user;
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

class _FlakyCourseRepository implements CourseRepository {
  int attempts = 0;
  Object? nextFailure;

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async {
    attempts += 1;
    if (nextFailure != null) {
      final err = nextFailure!;
      throw mapToAppException(err);
    }
    return [
      Course(
        id: 'c-recovered',
        creatorId: creatorId,
        title: 'Recovered Course After Retry',
        description: 'Loaded cleanly once network recovered.',
        pricePkr: 2499,
        inviteCode: 'PKAI2026',
        isPublished: true,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 20),
      ),
    ];
  }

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
}

class _FlakyEnrollmentRepository implements EnrollmentRepository {
  Object? loadFailure;
  final Set<String> enrolledCourseIds = {'c-dup'};

  static final Course dupCourse = Course(
    id: 'c-dup',
    creatorId: 'creator-2',
    title: 'Short-Form Video & Reels Monetization',
    description: 'Free cohort',
    pricePkr: 0,
    inviteCode: 'REELS26',
    isPublished: true,
    isFlagged: false,
    createdAt: DateTime.utc(2026, 12, 20),
  );

  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async {
    if (loadFailure != null) {
      throw mapToAppException(loadFailure!);
    }
    return [
      EnrolledCourseItem(
        course: dupCourse,
        enrollment: Enrollment(
          id: 'e-1',
          courseId: dupCourse.id,
          studentId: studentId,
          amountPaidPkr: 0,
          enrolledAt: DateTime.utc(2026, 12, 20),
        ),
        totalLessons: 2,
        completedLessons: 1,
      ),
    ];
  }

  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async {
    if (inviteCode.trim().toUpperCase() == 'REELS26') return dupCourse;
    return null;
  }

  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) async {
    if (enrolledCourseIds.contains(course.id)) {
      throw const AppException(
        'You are already enrolled in this course.',
        code: 'duplicate_enrollment',
      );
    }
    enrolledCourseIds.add(course.id);
    return Enrollment(
      id: 'e-2',
      courseId: course.id,
      studentId: studentId,
      amountPaidPkr: amountPaidPkr,
      enrolledAt: DateTime.utc(2026, 12, 21),
    );
  }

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
}

class _Http500DashboardRepo implements DashboardRepository {
  bool shouldFail = true;

  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async =>
      CreatorAnalytics.empty;

  @override
  Future<List<AppNotification>> getNotifications(String userId) async {
    if (shouldFail) {
      throw mapToAppException(
        const FunctionException(
          status: 500,
          details: {'error': 'Internal Server Error (HTTP 500)'},
        ),
      );
    }
    return const [];
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {}
  @override
  Future<void> markNotificationRead(String notificationId) async {}
  @override
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  }) async {}
}

void main() {
  final creator = UserProfile(
    id: 'creator-1',
    fullName: 'Zainab Tariq',
    email: 'zainab@creatorstudio.pk',
    role: UserRole.creator,
    plan: SubscriptionPlan.creator,
    aiGenerationsUsed: 2,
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
    tutorQuestionsUsed: 5,
    isSuspended: false,
    createdAt: DateTime.utc(2026, 12, 1),
  );

  group('Offline, Timeout, HTTP 500 & Duplicate Enrollment Recovery', () {
    testWidgets(
        'Creator Dashboard survives offline SocketException and recovers cleanly on Retry',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final flakyRepo = _FlakyCourseRepository()
        ..nextFailure = const SocketException('Failed host lookup');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_StubUserAuth(creator)),
            courseRepositoryProvider.overrideWithValue(flakyRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CreatorDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Retry'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Simulate connectivity restored
      flakyRepo.nextFailure = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Recovered Course After Retry'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Recovered Course After Retry'), findsOneWidget);
    });

    testWidgets(
        'Student My Learning handles Supabase TimeoutException and duplicate enrollment gracefully',
        (WidgetTester tester) async {
      final flakyEnr = _FlakyEnrollmentRepository()
        ..loadFailure = TimeoutException('Supabase request timed out');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_StubUserAuth(student)),
            enrollmentRepositoryProvider.overrideWithValue(flakyEnr),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StudentDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);

      // Recover from timeout
      flakyEnr.loadFailure = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        find.text('Short-Form Video & Reels Monetization'),
        findsOneWidget,
      );

      // Attempt duplicate enrollment in REELS26 -> surfaces friendly error snackbar
      await tester.tap(find.text('Enroll by Code'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Invite code'),
        'REELS26',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      expect(
        find.text('You are already enrolled in this course.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'NotificationsScreen displays HTTP 500 failure state and transitions to empty state on Retry',
        (WidgetTester tester) async {
      final dashRepo = _Http500DashboardRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_StubUserAuth(student)),
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Internal Server Error (HTTP 500)'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      dashRepo.shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text("You're all caught up"), findsOneWidget);
    });
  });
}
