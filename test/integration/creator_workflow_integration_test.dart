import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/features/agents/domain/approval_inbox_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/course_repository.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/module.dart';
import 'package:creator_course_studio/features/courses/presentation/courses_providers.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_models.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_repository.dart';
import 'package:creator_course_studio/features/dashboard/presentation/dashboard_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _CreatorAuthRepo implements AuthRepository {
  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => 'creator-1';

  @override
  Future<UserProfile?> getCurrentProfile() async => UserProfile(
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

class _CreatorCourseRepo implements CourseRepository {
  final List<Course> _courses = [
    Course(
      id: 'course-figma',
      creatorId: 'creator-1',
      title: 'UI/UX & Figma Design Systems',
      description: 'Semantic tokens & Auto Layout.',
      pricePkr: 1999,
      inviteCode: 'FIGMA26',
      isPublished: true,
      isFlagged: false,
      createdAt: DateTime.utc(2026, 12, 10),
    ),
  ];

  final Map<String, List<Module>> _modulesByCourse = {
    'course-figma': [
      const Module(
        id: 'mod-1',
        courseId: 'course-figma',
        title: 'Module 1: Design Tokens',
        orderIndex: 1,
      ),
    ],
  };

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async =>
      List.of(_courses);

  @override
  Future<CourseDetail> getCourseDetail(String courseId) async {
    final course = _courses.firstWhere((c) => c.id == courseId);
    final modules = _modulesByCourse[courseId] ?? const <Module>[];
    return CourseDetail(
      course: course,
      modules: [
        for (final m in modules)
          ModuleWithLessons(module: m, lessons: const <Lesson>[]),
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
    final course = Course(
      id: 'course-new-${_courses.length + 1}',
      creatorId: creatorId,
      title: title,
      description: description,
      pricePkr: pricePkr,
      inviteCode: 'NEWCRS26',
      thumbnailUrl: thumbnailUrl,
      isPublished: isPublished,
      isFlagged: false,
      createdAt: DateTime.utc(2026, 12, 25),
    );
    _courses.insert(0, course);
    _modulesByCourse[course.id] = [];
    return course;
  }

  @override
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  }) async {
    final mod = Module(
      id: 'mod-$orderIndex',
      courseId: courseId,
      title: title,
      orderIndex: orderIndex,
    );
    _modulesByCourse.putIfAbsent(courseId, () => []).add(mod);
    return mod;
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
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteCourse(String courseId) async =>
      _courses.removeWhere((c) => c.id == courseId);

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
}

class _CreatorInboxRepo implements ApprovalInboxRepository {
  final List<ApprovalItem> items = [
    ApprovalItem(
      id: 'draft-1',
      creatorId: 'creator-1',
      courseId: 'course-figma',
      lessonId: 'lesson-1',
      agentType: ApprovalAgentType.courseBuilder,
      title: 'AI Draft: Figma Variables Summary',
      payload: const {'summary': 'Draft Figma summary', 'questions': []},
      status: ApprovalStatus.pending,
      createdAt: DateTime.utc(2026, 12, 25),
    ),
    ApprovalItem(
      id: 'draft-2',
      creatorId: 'creator-1',
      courseId: 'course-figma',
      agentType: ApprovalAgentType.engagement,
      title: 'Engagement Nudge: Week 1',
      payload: const {
        'reminder_title': 'Keep going!',
        'reminder_body': 'Finish Module 1.',
      },
      status: ApprovalStatus.pending,
      createdAt: DateTime.utc(2026, 12, 26),
    ),
  ];

  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async =>
      List.of(items);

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
    final idx = items.indexWhere((e) => e.id == item.id);
    items[idx] = updated;
    return updated;
  }

  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) async {
    final updated = ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.rejected,
    );
    final idx = items.indexWhere((e) => e.id == item.id);
    items[idx] = updated;
    return updated;
  }
}

class _CreatorDashboardRepo implements DashboardRepository {
  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async =>
      const CreatorAnalytics(
        totalEnrollments: 12,
        totalRevenuePkr: 23988,
        publishedCourses: 1,
        totalCourses: 1,
        pendingInboxCount: 2,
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
}

void main() {
  testWidgets(
      'Creator workflow: views KPIs, opens Course Builder, adds module, and approves/rejects inbox drafts',
      (WidgetTester tester) async {
    final courseRepo = _CreatorCourseRepo();
    final inboxRepo = _CreatorInboxRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_CreatorAuthRepo()),
          courseRepositoryProvider.overrideWithValue(courseRepo),
          approvalInboxRepositoryProvider.overrideWithValue(inboxRepo),
          dashboardRepositoryProvider
              .overrideWithValue(_CreatorDashboardRepo()),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify KPIs on Creator Dashboard
    expect(find.text('Creator Studio'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('23,988'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Modules & Lessons'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('UI/UX & Figma Design Systems'), findsOneWidget);

    // 2. Open Course Builder and add a new module
    await tester.tap(find.text('Modules & Lessons'));
    await tester.pumpAndSettle();

    expect(find.text('Course Builder'), findsOneWidget);
    expect(find.text('Module 1: Design Tokens'), findsOneWidget);

    await tester.tap(find.text('Add Module'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Module title'),
      'Module 2: Handoff Specs',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Module 2: Handoff Specs'), findsOneWidget);

    // 3. Navigate via Floating Nav Bar to Approval Inbox
    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();

    expect(find.text('Approval Inbox'), findsOneWidget);
    expect(find.text('Pending (2)'), findsOneWidget);

    // Quick-reject second draft
    await tester.tap(find.text('Reject').last);
    await tester.pumpAndSettle();
    expect(find.text('Pending (1)'), findsOneWidget);

    // Review, edit, and approve first draft
    await tester.tap(find.text('AI Draft: Figma Variables Summary'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Draft Figma summary'),
      'Creator-approved semantic tokens summary.',
    );
    await tester.ensureVisible(find.text('Approve & Publish'));
    await tester.tap(find.text('Approve & Publish'));
    await tester.pumpAndSettle();

    expect(find.text('Pending (0)'), findsOneWidget);
    expect(
      inboxRepo.items.first.payload['summary'],
      'Creator-approved semantic tokens summary.',
    );
  });
}
