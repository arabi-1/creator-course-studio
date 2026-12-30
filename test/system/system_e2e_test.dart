import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/features/admin/domain/admin_repository.dart';
import 'package:creator_course_studio/features/admin/domain/moderation_report.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_providers.dart';
import 'package:creator_course_studio/features/agents/domain/agent_models.dart';
import 'package:creator_course_studio/features/agents/domain/agents_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_inbox_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/domain/quiz_models.dart';
import 'package:creator_course_studio/features/agents/domain/student_learning_extras_repository.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/agents/presentation/ai_service_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/student_extras_providers.dart';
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
import 'package:creator_course_studio/features/dashboard/presentation/dashboard_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shared in-memory multi-role backend simulating Supabase across Creator,
/// Student, and Admin sessions within a single E2E test harness.
class SharedSystemBackend
    implements
        AuthRepository,
        CourseRepository,
        EnrollmentRepository,
        ApprovalInboxRepository,
        AgentsRepository,
        StudentLearningExtrasRepository,
        DashboardRepository,
        AdminRepository {
  UserProfile? activeUser;

  final Map<String, UserProfile> profilesByEmail = {
    'zainab@creatorstudio.pk': UserProfile(
      id: 'creator-1',
      fullName: 'Zainab Tariq',
      email: 'zainab@creatorstudio.pk',
      role: UserRole.creator,
      plan: SubscriptionPlan.creator,
      aiGenerationsUsed: 2,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
    'hamza@student.pk': UserProfile(
      id: 'student-1',
      fullName: 'Hamza Raza',
      email: 'hamza@student.pk',
      role: UserRole.student,
      plan: SubscriptionPlan.free,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 1,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 2),
    ),
    'admin@creatorstudio.pk': UserProfile(
      id: 'admin-1',
      fullName: 'Bilal Ahmed',
      email: 'admin@creatorstudio.pk',
      role: UserRole.admin,
      plan: SubscriptionPlan.pro,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
  };

  final List<Course> courses = [];
  final List<Module> modules = [];
  final List<Lesson> lessons = [];
  final List<Enrollment> enrollments = [];
  final Map<String, LessonProgress> progressByKey = {};
  final List<ApprovalItem> inbox = [];
  final List<TutorMessage> tutorMessages = [];
  final List<AppNotification> notifications = [];
  final List<ModerationReport> reports = [];

  // --- AuthRepository ---
  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => activeUser?.id;

  @override
  Future<UserProfile?> getCurrentProfile() async => activeUser;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    activeUser = profilesByEmail[email.toLowerCase()]!;
    return activeUser!;
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {
    activeUser = null;
  }

  // --- CourseRepository ---
  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async =>
      courses.where((c) => c.creatorId == creatorId).toList();

  @override
  Future<CourseDetail> getCourseDetail(String courseId) async {
    final course = courses.firstWhere((c) => c.id == courseId);
    final courseMods = modules.where((m) => m.courseId == courseId).toList();
    return CourseDetail(
      course: course,
      modules: [
        for (final m in courseMods)
          ModuleWithLessons(
            module: m,
            lessons: lessons.where((l) => l.moduleId == m.id).toList(),
          ),
      ],
    );
  }

  @override
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) async {
    final created = Course(
      id: 'course-${courses.length + 1}',
      creatorId: creatorId,
      title: title,
      description: description,
      pricePkr: pricePkr,
      inviteCode: 'FIGMA26',
      thumbnailUrl: thumbnailUrl,
      isPublished: isPublished,
      isFlagged: false,
      createdAt: DateTime.utc(2026, 12, 26),
    );
    courses.add(created);

    final mod = Module(
      id: 'mod-${modules.length + 1}',
      courseId: created.id,
      title: 'Module 1: Core Foundations',
      orderIndex: 1,
    );
    modules.add(mod);
    lessons.add(
      Lesson(
        id: 'lesson-${lessons.length + 1}',
        moduleId: mod.id,
        title: 'Semantic Tokens & Auto Layout',
        videoUrl: null,
        durationSeconds: 360,
        transcript: 'Bind UI components to Semantic Tokens on an 8pt grid.',
        summary: 'Use Semantic Tokens for Light and Dark modes.',
        isPublished: true,
        orderIndex: 1,
      ),
    );
    return created;
  }

  @override
  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  }) async {
    final idx = courses.indexWhere((c) => c.id == courseId);
    final updated = courses[idx].copyWith(
      title: title,
      description: description,
      pricePkr: pricePkr,
      isPublished: isPublished,
    );
    courses[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteCourse(String courseId) async =>
      courses.removeWhere((c) => c.id == courseId);

  @override
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  }) async {
    final mod = Module(
      id: 'mod-${modules.length + 1}',
      courseId: courseId,
      title: title,
      orderIndex: orderIndex,
    );
    modules.add(mod);
    return mod;
  }

  @override
  Future<Module> updateModule({
    required String moduleId,
    String? title,
    int? orderIndex,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteModule(String moduleId) => throw UnimplementedError();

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
  Future<void> deleteLesson(String lessonId) => throw UnimplementedError();

  @override
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) =>
      throw UnimplementedError();

  // --- EnrollmentRepository ---
  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async {
    final code = inviteCode.trim().toUpperCase();
    for (final c in courses) {
      if (c.inviteCode == code && c.isPublished && !c.isFlagged) return c;
    }
    return null;
  }

  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) async {
    final enr = Enrollment(
      id: 'enr-${enrollments.length + 1}',
      courseId: course.id,
      studentId: studentId,
      amountPaidPkr: amountPaidPkr,
      enrolledAt: DateTime.utc(2026, 12, 26),
    );
    enrollments.add(enr);
    return enr;
  }

  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async {
    final result = <EnrolledCourseItem>[];
    for (final enr in enrollments.where((e) => e.studentId == studentId)) {
      final course = courses.firstWhere((c) => c.id == enr.courseId);
      final courseModIds =
          modules.where((m) => m.courseId == course.id).map((m) => m.id).toSet();
      final courseLessons =
          lessons.where((l) => courseModIds.contains(l.moduleId)).toList();
      final completed = courseLessons
          .where((l) => progressByKey['$studentId:${l.id}']?.completed == true)
          .length;
      result.add(
        EnrolledCourseItem(
          course: course,
          enrollment: enr,
          totalLessons: courseLessons.length,
          completedLessons: completed,
        ),
      );
    }
    return result;
  }

  @override
  Future<Map<String, LessonProgress>> getCourseLessonProgress({
    required String courseId,
    required String studentId,
  }) async {
    final map = <String, LessonProgress>{};
    for (final entry in progressByKey.entries) {
      if (entry.key.startsWith('$studentId:')) {
        map[entry.value.lessonId] = entry.value;
      }
    }
    return map;
  }

  @override
  Future<LessonProgress> upsertLessonProgress({
    required String lessonId,
    required String studentId,
    required int lastPositionSeconds,
    required bool completed,
  }) async {
    final saved = LessonProgress(
      id: 'lp-$lessonId',
      lessonId: lessonId,
      studentId: studentId,
      lastPositionSeconds: lastPositionSeconds,
      completed: completed,
      updatedAt: DateTime.utc(2026, 12, 26),
    );
    progressByKey['$studentId:$lessonId'] = saved;
    return saved;
  }

  // --- ApprovalInboxRepository ---
  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async =>
      inbox.where((i) => i.creatorId == creatorId).toList();

  @override
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) async {
    final updated = ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.approved,
      editedPayload: editedPayload,
    );
    final idx = inbox.indexWhere((e) => e.id == item.id);
    inbox[idx] = updated;

    if (updated.agentType == ApprovalAgentType.tutorEscalation) {
      final studentId = updated.payload['student_id'] as String?;
      final reply = updated.payload['creator_reply'] as String? ?? '';
      if (studentId != null && reply.isNotEmpty) {
        notifications.insert(
          0,
          AppNotification(
            id: 'notif-${notifications.length + 1}',
            userId: studentId,
            title: 'Creator Reply from Zainab Tariq',
            body: reply,
            isRead: false,
            createdAt: DateTime.utc(2026, 12, 27),
          ),
        );
      }
    }
    return updated;
  }

  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) async {
    final updated = ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.rejected,
    );
    final idx = inbox.indexWhere((e) => e.id == item.id);
    inbox[idx] = updated;
    return updated;
  }

  // --- AgentsRepository ---
  @override
  Future<TutorAnswerResult> askTutor({
    required String courseId,
    required String question,
  }) async {
    final isOffSyllabus = question.toLowerCase().contains('rtl');
    final msgId = 'tm-${tutorMessages.length + 1}';
    if (isOffSyllabus) {
      final course = courses.firstWhere((c) => c.id == courseId);
      final approvalId = 'esc-${inbox.length + 1}';
      inbox.insert(
        0,
        ApprovalItem(
          id: approvalId,
          creatorId: course.creatorId,
          courseId: courseId,
          agentType: ApprovalAgentType.tutorEscalation,
          title: 'Escalated Tutor Question: RTL Mirroring',
          payload: {
            'student_id': activeUser!.id,
            'student_name': activeUser!.fullName,
            'question': question,
          },
          status: ApprovalStatus.pending,
          createdAt: DateTime.utc(2026, 12, 27),
        ),
      );
      const ans = 'Not found in transcripts; escalated to your creator.';
      tutorMessages.add(
        TutorMessage(
          id: msgId,
          courseId: courseId,
          studentId: activeUser!.id,
          question: question,
          answer: ans,
          citedLessonTitle: null,
          escalated: true,
          createdAt: DateTime.utc(2026, 12, 27),
        ),
      );
      return TutorAnswerResult(
        messageId: msgId,
        answer: ans,
        citedLessonTitle: null,
        confidence: TutorConfidence.low,
        shouldEscalate: true,
        escalationApprovalId: approvalId,
        matchedChunksCount: 0,
      );
    }

    const ans = 'Bind components to Semantic Tokens on an 8pt grid.';
    tutorMessages.add(
      TutorMessage(
        id: msgId,
        courseId: courseId,
        studentId: activeUser!.id,
        question: question,
        answer: ans,
        citedLessonTitle: 'Semantic Tokens & Auto Layout',
        escalated: false,
        createdAt: DateTime.utc(2026, 12, 27),
      ),
    );
    return TutorAnswerResult(
      messageId: msgId,
      answer: ans,
      citedLessonTitle: 'Semantic Tokens & Auto Layout',
      confidence: TutorConfidence.high,
      shouldEscalate: false,
      matchedChunksCount: 3,
    );
  }

  @override
  Future<CourseBuilderResult> runCourseBuilder({
    required String lessonId,
    String? transcript,
  }) =>
      throw UnimplementedError();

  @override
  Future<EngagementReportResult> runEngagementScan({
    required String courseId,
    int inactiveDays = 7,
  }) =>
      throw UnimplementedError();

  // --- StudentLearningExtrasRepository ---
  @override
  Future<List<TutorMessage>> getTutorMessages({
    required String courseId,
    required String studentId,
  }) async =>
      tutorMessages
          .where((m) => m.courseId == courseId && m.studentId == studentId)
          .toList();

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

  // --- DashboardRepository ---
  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async {
    final ownedIds =
        courses.where((c) => c.creatorId == creatorId).map((c) => c.id).toSet();
    final courseEnrs =
        enrollments.where((e) => ownedIds.contains(e.courseId)).toList();
    final revenue =
        courseEnrs.fold<int>(0, (sum, item) => sum + item.amountPaidPkr);
    return CreatorAnalytics(
      totalEnrollments: courseEnrs.length,
      totalRevenuePkr: revenue,
      publishedCourses: courses
          .where((c) => c.creatorId == creatorId && c.isPublished)
          .length,
      totalCourses: ownedIds.length,
      pendingInboxCount:
          inbox.where((i) => i.creatorId == creatorId && i.isPending).length,
    );
  }

  @override
  Future<List<AppNotification>> getNotifications(String userId) async =>
      notifications.where((n) => n.userId == userId).toList();

  @override
  Future<void> markNotificationRead(String notificationId) async {}

  @override
  Future<void> markAllNotificationsRead(String userId) async {}

  @override
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  }) async {}

  // --- AdminRepository ---
  @override
  Future<List<UserProfile>> getAllProfiles() async =>
      profilesByEmail.values.toList();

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
  }) async {
    final idx = courses.indexWhere((c) => c.id == courseId);
    final updated = courses[idx].copyWith(
      isFlagged: isFlagged,
      isPublished: isPublished,
    );
    courses[idx] = updated;
    return updated;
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
      'System E2E Scenario 1: Creator publishes course -> Student enrolls via PKR checkout -> completes lesson & verifies creator revenue',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = SharedSystemBackend();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(backend),
          courseRepositoryProvider.overrideWithValue(backend),
          enrollmentRepositoryProvider.overrideWithValue(backend),
          approvalInboxRepositoryProvider.overrideWithValue(backend),
          agentsRepositoryProvider.overrideWithValue(backend),
          studentLearningExtrasRepositoryProvider.overrideWithValue(backend),
          dashboardRepositoryProvider.overrideWithValue(backend),
          adminRepositoryProvider.overrideWithValue(backend),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> signIn(String email) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        email,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'DemoPass123!',
      );
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();
    }

    // 1. Creator signs in and creates + publishes FIGMA26 (PKR 1,999)
    await signIn('zainab@creatorstudio.pk');
    expect(find.text('Creator Studio'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('New Course'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('New Course'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Course title'),
      'Figma Design Systems Bootcamp',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description'),
      'Complete design token architecture for Pakistani UI designers.',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price (PKR)'),
      '1999',
    );
    await tester.ensureVisible(find.text('Publish course'));
    await tester.tap(find.text('Publish course'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Create Course').last,
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Course').last);
    await tester.pumpAndSettle();

    // Sign out of Creator
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    // 2. Student signs in, enrolls via FIGMA26, pays PKR 1,999, and completes lesson
    await signIn('hamza@student.pk');
    expect(find.text('My Learning'), findsOneWidget);

    await tester.tap(find.text('Enroll by Code'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Invite code'),
      'FIGMA26',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Simulated PKR Checkout'), findsOneWidget);
    await tester.ensureVisible(find.text('Pay PKR 1999 & Enroll'));
    await tester.tap(find.text('Pay PKR 1999 & Enroll'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Figma Design Systems Bootcamp'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Figma Design Systems Bootcamp'));
    await tester.pumpAndSettle();

    ScaffoldMessenger.of(tester.element(find.text('Modules')))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Mark Complete'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Mark Complete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Complete'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('100% complete'), findsOneWidget);

    expect(backend.enrollments.single.amountPaidPkr, 1999);
  });

  testWidgets(
      'System E2E Scenario 2: Student AI Tutor escalation -> Creator Inbox reply -> Student notification -> Admin flags course',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = SharedSystemBackend();
    final createdCourse = await backend.createCourse(
      creatorId: 'creator-1',
      title: 'Figma Design Systems Bootcamp',
      description: 'Design systems & tokens.',
      pricePkr: 0,
      isPublished: true,
    );
    await backend.enrollInCourse(
      course: createdCourse,
      studentId: 'student-1',
      amountPaidPkr: 0,
    );
    backend.reports.add(
      ModerationReport(
        id: 'rep-e2e-1',
        reporterId: 'student-1',
        courseId: createdCourse.id,
        reason: 'Please review external asset link in Module 1.',
        status: ModerationReportStatus.open,
        createdAt: DateTime.utc(2026, 12, 27),
        courseTitle: createdCourse.title,
        reporterName: 'Hamza Raza',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(backend),
          courseRepositoryProvider.overrideWithValue(backend),
          enrollmentRepositoryProvider.overrideWithValue(backend),
          approvalInboxRepositoryProvider.overrideWithValue(backend),
          agentsRepositoryProvider.overrideWithValue(backend),
          studentLearningExtrasRepositoryProvider.overrideWithValue(backend),
          dashboardRepositoryProvider.overrideWithValue(backend),
          adminRepositoryProvider.overrideWithValue(backend),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> signIn(String email) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        email,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'DemoPass123!',
      );
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();
    }

    // 1. Student signs in, opens AI Tutor via bottom nav, and triggers RTL escalation
    await signIn('hamza@student.pk');
    await tester.tap(find.text('AI Tutor').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'How do we mirror RTL icons automatically in Figma?',
    );
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Escalated to Creator'), findsOneWidget);
    expect(backend.inbox.length, 1);
    expect(backend.inbox.single.agentType, ApprovalAgentType.tutorEscalation);

    // Return to Student dashboard and sign out
    await tester.pageBack();
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(tester.element(find.text('My Learning')))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    // 2. Creator signs in, opens Approval Inbox, replies to escalation & approves
    await signIn('zainab@creatorstudio.pk');
    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();

    expect(
      find.text('Escalated Tutor Question: RTL Mirroring'),
      findsOneWidget,
    );
    await tester.tap(find.text('Escalated Tutor Question: RTL Mirroring'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Your Reply (sent to student notifications on approval)',
      ),
      'Use Figma Auto Layout reverse horizontal direction with mirrored icon variants.',
    );
    await tester.ensureVisible(find.text('Send Reply & Approve'));
    await tester.tap(find.text('Send Reply & Approve'));
    await tester.pumpAndSettle();

    expect(backend.notifications.length, 1);

    await tester.pageBack();
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(tester.element(find.text('Creator Studio')))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    // 3. Student verifies Creator reply arrived in In-App Notifications
    await signIn('hamza@student.pk');
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    expect(find.text('Creator Reply from Zainab Tariq'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    // 4. Admin signs in, flags the reported course, and resolves the open report
    await signIn('admin@creatorstudio.pk');
    expect(find.text('Admin Moderation'), findsOneWidget);

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flag'));
    await tester.pumpAndSettle();
    expect(find.text('Flagged'), findsOneWidget);
    // Flagged course can no longer be discovered by new invite-code lookups
    expect(await backend.findCourseByInviteCode('FIGMA26'), isNull);

    await tester.tap(find.text('Reports (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resolve'));
    await tester.pumpAndSettle();
    expect(find.text('No open moderation reports!'), findsOneWidget);
  });
}
