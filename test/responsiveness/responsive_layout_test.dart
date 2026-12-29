import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/features/admin/domain/admin_repository.dart';
import 'package:creator_course_studio/features/admin/domain/moderation_report.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_providers.dart';
import 'package:creator_course_studio/features/agents/domain/approval_inbox_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/domain/quiz_models.dart';
import 'package:creator_course_studio/features/agents/domain/student_learning_extras_repository.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/agents/presentation/ai_tutor_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/student_extras_providers.dart';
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
import 'package:creator_course_studio/features/courses/presentation/course_player_screen.dart';
import 'package:creator_course_studio/features/courses/presentation/courses_providers.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_models.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_repository.dart';
import 'package:creator_course_studio/features/dashboard/presentation/creator_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/features/dashboard/presentation/dashboard_providers.dart';
import 'package:creator_course_studio/features/dashboard/presentation/student_dashboard_placeholder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ResponsiveStubBackend
    implements
        AuthRepository,
        CourseRepository,
        EnrollmentRepository,
        ApprovalInboxRepository,
        StudentLearningExtrasRepository,
        DashboardRepository,
        AdminRepository {
  _ResponsiveStubBackend(this.user);
  final UserProfile? user;

  static final Course sampleCourse = Course(
    id: 'c-figma',
    creatorId: 'creator-1',
    title: 'UI/UX & Figma Design Systems',
    description: 'Semantic tokens & responsive Auto Layout.',
    pricePkr: 1999,
    inviteCode: 'FIGMA26',
    isPublished: true,
    isFlagged: false,
    createdAt: DateTime.utc(2026, 12, 20),
  );

  static const Lesson sampleLesson = Lesson(
    id: 'l-1',
    moduleId: 'm-1',
    title: 'Semantic Color Variables',
    videoUrl: null,
    durationSeconds: 480,
    transcript: 'Bind UI elements to semantic tokens.',
    summary: 'Use Primitive and Semantic variable collections.',
    isPublished: true,
    orderIndex: 1,
  );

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
  Future<List<Course>> getCreatorCourses(String creatorId) async =>
      [sampleCourse];
  @override
  Future<CourseDetail> getCourseDetail(String courseId) async => CourseDetail(
        course: sampleCourse,
        modules: const [
          ModuleWithLessons(
            module: Module(
              id: 'm-1',
              courseId: 'c-figma',
              title: 'Module 1: Tokens',
              orderIndex: 1,
            ),
            lessons: [sampleLesson],
          ),
        ],
      );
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
  Future<Course?> findCourseByInviteCode(String inviteCode) async =>
      sampleCourse;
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
        EnrolledCourseItem(
          course: sampleCourse,
          enrollment: Enrollment(
            id: 'e-1',
            courseId: sampleCourse.id,
            studentId: studentId,
            amountPaidPkr: 1999,
            enrolledAt: DateTime.utc(2026, 12, 20),
          ),
          totalLessons: 3,
          completedLessons: 1,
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
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async => [
        ApprovalItem(
          id: 'in-1',
          creatorId: creatorId,
          courseId: sampleCourse.id,
          agentType: ApprovalAgentType.courseBuilder,
          title: 'AI Draft: Lesson 1 Summary & Quiz',
          payload: const {'summary': 'Bind semantic tokens cleanly.'},
          status: ApprovalStatus.pending,
          createdAt: DateTime.utc(2026, 12, 20),
        ),
      ];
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
  Future<List<TutorMessage>> getTutorMessages({
    required String courseId,
    required String studentId,
  }) async =>
      [
        TutorMessage(
          id: 'tm-1',
          courseId: courseId,
          studentId: studentId,
          question: 'What contrast ratio is required?',
          answer: '4.5:1 minimum contrast for body text.',
          citedLessonTitle: 'Semantic Color Variables',
          escalated: false,
          createdAt: DateTime.utc(2026, 12, 20),
        ),
      ];
  @override
  Future<LessonQuiz?> getPublishedLessonQuiz(String lessonId) async => null;
  @override
  Future<List<QuizAttempt>> getStudentQuizAttempts({
    required String quizId,
    required String studentId,
  }) async =>
      const [];
  @override
  Future<QuizAttempt> submitQuizAttempt({
    required String quizId,
    required String studentId,
    required int score,
    required int total,
  }) =>
      throw UnimplementedError();

  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async =>
      const CreatorAnalytics(
        totalEnrollments: 18,
        totalRevenuePkr: 35982,
        publishedCourses: 1,
        totalCourses: 1,
        pendingInboxCount: 1,
      );
  @override
  Future<List<AppNotification>> getNotifications(String userId) async =>
      const [];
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
  Future<List<UserProfile>> getAllProfiles() async => [if (user != null) user!];
  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) =>
      throw UnimplementedError();
  @override
  Future<List<AdminCourseItem>> getAllCourses() async => [
        AdminCourseItem(
          course: sampleCourse,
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

Future<void> pumpResponsiveScreen({
  required WidgetTester tester,
  required Size viewport,
  required ThemeMode themeMode,
  required Widget screen,
  required UserProfile? user,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final stub = _ResponsiveStubBackend(user);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(stub),
        courseRepositoryProvider.overrideWithValue(stub),
        enrollmentRepositoryProvider.overrideWithValue(stub),
        approvalInboxRepositoryProvider.overrideWithValue(stub),
        studentLearningExtrasRepositoryProvider.overrideWithValue(stub),
        dashboardRepositoryProvider.overrideWithValue(stub),
        adminRepositoryProvider.overrideWithValue(stub),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        themeMode: themeMode,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          );
        },
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  final exception = tester.takeException();
  if (exception != null) {
    fail(
      'Overflow/Exception on ${screen.runtimeType} ($viewport, scale=$textScale):\n'
      '${exception is FlutterError ? exception.toStringDeep() : exception}',
    );
  }
}

void main() {
  final creator = UserProfile(
    id: 'creator-1',
    fullName: 'Zainab Tariq',
    email: 'zainab@creatorstudio.pk',
    role: UserRole.creator,
    plan: SubscriptionPlan.creator,
    aiGenerationsUsed: 6,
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

  const mobileBreakpoints = <(String, Size)>[
    ('320x568 Small Phone', Size(320, 568)),
    ('390x844 Standard Mobile', Size(390, 844)),
    ('430x932 Large Phone', Size(430, 932)),
  ];

  group('Mobile Responsiveness (320px, 390px, 430px) in Light & Dark modes', () {
    for (final (label, size) in mobileBreakpoints) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final modeName = mode == ThemeMode.light ? 'Light' : 'Dark';

        testWidgets('$label [$modeName] renders all 7 primary screens cleanly',
            (WidgetTester tester) async {
          final screens = <(Widget, UserProfile?)>[
            (const LoginScreen(), null),
            (const CreatorDashboardPlaceholderScreen(), creator),
            (const StudentDashboardPlaceholderScreen(), student),
            (const CoursePlayerScreen(courseId: 'c-figma'), student),
            (const ApprovalInboxScreen(), creator),
            (const AiTutorScreen(courseId: 'c-figma'), student),
            (const AdminDashboardPlaceholderScreen(), admin),
          ];

          for (final (screen, profile) in screens) {
            await pumpResponsiveScreen(
              tester: tester,
              viewport: size,
              themeMode: mode,
              screen: screen,
              user: profile,
            );
          }
        });
      }
    }
  });

  const largeBreakpoints = <(String, Size)>[
    ('768x1024 Tablet', Size(768, 1024)),
    ('1440x900 Desktop Web', Size(1440, 900)),
  ];

  group('Tablet (768px), Desktop (1440px) & 1.3x Accessibility Text Scaling',
      () {
    for (final (label, size) in largeBreakpoints) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final modeName = mode == ThemeMode.light ? 'Light' : 'Dark';

        testWidgets('$label [$modeName] renders all 7 primary screens cleanly',
            (WidgetTester tester) async {
          final screens = <(Widget, UserProfile?)>[
            (const LoginScreen(), null),
            (const CreatorDashboardPlaceholderScreen(), creator),
            (const StudentDashboardPlaceholderScreen(), student),
            (const CoursePlayerScreen(courseId: 'c-figma'), student),
            (const ApprovalInboxScreen(), creator),
            (const AiTutorScreen(courseId: 'c-figma'), student),
            (const AdminDashboardPlaceholderScreen(), admin),
          ];

          for (final (screen, profile) in screens) {
            await pumpResponsiveScreen(
              tester: tester,
              viewport: size,
              themeMode: mode,
              screen: screen,
              user: profile,
            );
          }
        });
      }
    }

    for (final (label, size) in const [
      ('390x844 Mobile @ 1.3x TextScale', Size(390, 844)),
      ('768x1024 Tablet @ 1.3x TextScale', Size(768, 1024)),
      ('1440x900 Desktop @ 1.3x TextScale', Size(1440, 900)),
    ]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final modeName = mode == ThemeMode.light ? 'Light' : 'Dark';

        testWidgets('$label [$modeName] renders with 0 overflows',
            (WidgetTester tester) async {
          final screens = <(Widget, UserProfile?)>[
            (const LoginScreen(), null),
            (const CreatorDashboardPlaceholderScreen(), creator),
            (const StudentDashboardPlaceholderScreen(), student),
            (const CoursePlayerScreen(courseId: 'c-figma'), student),
            (const ApprovalInboxScreen(), creator),
            (const AiTutorScreen(courseId: 'c-figma'), student),
            (const AdminDashboardPlaceholderScreen(), admin),
          ];

          for (final (screen, profile) in screens) {
            await pumpResponsiveScreen(
              tester: tester,
              viewport: size,
              themeMode: mode,
              screen: screen,
              user: profile,
              textScale: 1.3,
            );
          }
        });
      }
    }
  });
}
