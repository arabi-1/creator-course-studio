import 'dart:async';
import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/theme/theme_provider.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryAuthRepository implements AuthRepository {
  UserProfile? profile;
  final StreamController<String?> controller =
      StreamController<String?>.broadcast();

  @override
  Stream<String?> authStateChanges() => controller.stream;

  @override
  String? get currentUserId => profile?.id;

  @override
  Future<UserProfile?> getCurrentProfile() async => profile;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    profile = UserProfile(
      id: 'creator-1',
      fullName: 'Zainab Tariq',
      email: email,
      role: UserRole.creator,
      plan: SubscriptionPlan.creator,
      aiGenerationsUsed: 2,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    );
    controller.add(profile!.id);
    return profile!;
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    profile = UserProfile(
      id: 'new-user-1',
      fullName: fullName,
      email: email,
      role: role,
      plan: SubscriptionPlan.free,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    );
    return profile!;
  }

  @override
  Future<void> signOut() async {
    profile = null;
    controller.add(null);
  }
}

class _InMemoryCourseRepository implements CourseRepository {
  final List<Course> courses = [];

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async =>
      courses.where((c) => c.creatorId == creatorId).toList();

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
      createdAt: DateTime.utc(2026, 12, 20),
    );
    courses.insert(0, created);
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
      thumbnailUrl: thumbnailUrl,
      clearThumbnailUrl: clearThumbnailUrl,
      isPublished: isPublished,
    );
    courses[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteCourse(String courseId) async {
    courses.removeWhere((c) => c.id == courseId);
  }

  @override
  Future<CourseDetail> getCourseDetail(String courseId) =>
      throw UnimplementedError();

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
  }) async =>
      'https://cdn.example.com/$folder/$fileName';
}

class _InMemoryInboxRepo implements ApprovalInboxRepository {
  _InMemoryInboxRepo(this.items);
  final List<ApprovalItem> items;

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

class _InMemoryDashboardRepo implements DashboardRepository {
  _InMemoryDashboardRepo(this.notifications);
  List<AppNotification> notifications;

  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async =>
      const CreatorAnalytics(
        totalEnrollments: 4,
        totalRevenuePkr: 6997,
        publishedCourses: 2,
        totalCourses: 2,
        pendingInboxCount: 1,
      );

  @override
  Future<List<AppNotification>> getNotifications(String userId) async =>
      List.of(notifications);

  @override
  Future<void> markNotificationRead(String notificationId) async {
    notifications = [
      for (final n in notifications)
        if (n.id == notificationId) n.copyWith(isRead: true) else n,
    ];
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    notifications = [
      for (final n in notifications) n.copyWith(isRead: true),
    ];
  }

  @override
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  }) async {}
}

void main() {
  group('Riverpod Notifiers & Controllers', () {
    test('ThemeModeNotifier toggles between Light and Dark and supports setMode',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.light);
      container.read(themeModeProvider.notifier).toggle();
      expect(container.read(themeModeProvider), ThemeMode.dark);
      container.read(themeModeProvider.notifier).toggle();
      expect(container.read(themeModeProvider), ThemeMode.light);
      container.read(themeModeProvider.notifier).setMode(ThemeMode.system);
      expect(container.read(themeModeProvider), ThemeMode.system);
    });

    test('AuthController handles signIn, refreshProfile, signOut, and signUp',
        () async {
      final authRepo = _InMemoryAuthRepository();
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
      );
      addTearDown(() {
        authRepo.controller.close();
        container.dispose();
      });

      expect(await container.read(authControllerProvider.future), isNull);

      final signedIn = await container
          .read(authControllerProvider.notifier)
          .signIn(email: 'zainab@creatorstudio.pk', password: 'DemoPass123!');
      expect(signedIn.role, UserRole.creator);
      expect(container.read(authControllerProvider).valueOrNull?.id, 'creator-1');

      authRepo.profile = signedIn.copyWith(aiGenerationsUsed: 7);
      await container.read(authControllerProvider.notifier).refreshProfile();
      expect(
        container.read(authControllerProvider).valueOrNull?.aiGenerationsUsed,
        7,
      );

      await container.read(authControllerProvider.notifier).signOut();
      expect(container.read(authControllerProvider).valueOrNull, isNull);

      final registered = await container
          .read(authControllerProvider.notifier)
          .signUp(
            fullName: 'Ayesha Siddiqui',
            email: 'ayesha@student.pk',
            password: 'DemoPass123!',
            role: UserRole.student,
          );
      expect(registered.role, UserRole.student);
    });

    test('CreatorCoursesController, ApprovalInboxController & NotificationsController update state',
        () async {
      final authRepo = _InMemoryAuthRepository()
        ..profile = UserProfile(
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
      final courseRepo = _InMemoryCourseRepository();
      final inboxRepo = _InMemoryInboxRepo([
        ApprovalItem(
          id: 'in-1',
          creatorId: 'creator-1',
          courseId: 'course-1',
          agentType: ApprovalAgentType.courseBuilder,
          title: 'Draft 1',
          payload: const {'summary': 'Draft'},
          status: ApprovalStatus.pending,
          createdAt: DateTime.utc(2026, 12, 20),
        ),
        ApprovalItem(
          id: 'in-2',
          creatorId: 'creator-1',
          courseId: 'course-1',
          agentType: ApprovalAgentType.engagement,
          title: 'Draft 2',
          payload: const {'reminder_title': 'Ping'},
          status: ApprovalStatus.pending,
          createdAt: DateTime.utc(2026, 12, 21),
        ),
      ]);
      final dashRepo = _InMemoryDashboardRepo([
        AppNotification(
          id: 'n-1',
          userId: 'creator-1',
          title: 'Alert 1',
          body: 'Body 1',
          isRead: false,
          createdAt: DateTime.utc(2026, 12, 20),
        ),
        AppNotification(
          id: 'n-2',
          userId: 'creator-1',
          title: 'Alert 2',
          body: 'Body 2',
          isRead: false,
          createdAt: DateTime.utc(2026, 12, 21),
        ),
      ]);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          courseRepositoryProvider.overrideWithValue(courseRepo),
          approvalInboxRepositoryProvider.overrideWithValue(inboxRepo),
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
        ],
      );
      addTearDown(() {
        authRepo.controller.close();
        container.dispose();
      });

      await container.read(authControllerProvider.future);

      // Courses create -> togglePublish -> delete
      await container.read(creatorCoursesProvider.future);
      final created = await container
          .read(creatorCoursesProvider.notifier)
          .createCourse(
            title: 'Figma Design Systems',
            description: 'Tokens & Auto Layout',
            pricePkr: 1999,
          );
      expect(created.isPublished, isFalse);

      final published = await container
          .read(creatorCoursesProvider.notifier)
          .togglePublish(created);
      expect(published.isPublished, isTrue);

      await container
          .read(creatorCoursesProvider.notifier)
          .deleteCourse(created.id);
      expect(container.read(creatorCoursesProvider).valueOrNull, isEmpty);

      // Approval Inbox approve & reject
      final inbox = await container.read(approvalInboxProvider.future);
      expect(inbox.where((i) => i.isPending).length, 2);

      await container.read(approvalInboxProvider.notifier).approveItem(
            item: inbox[0],
            editedPayload: const {'summary': 'Approved summary'},
          );
      await container.read(approvalInboxProvider.notifier).rejectItem(inbox[1]);

      final updatedInbox = container.read(approvalInboxProvider).valueOrNull!;
      expect(updatedInbox[0].status, ApprovalStatus.approved);
      expect(updatedInbox[1].status, ApprovalStatus.rejected);

      // Notifications unread count -> markRead -> markAllRead
      final notes = await container.read(notificationsProvider.future);
      expect(container.read(unreadNotificationsCountProvider), 2);
      await container.read(notificationsProvider.notifier).markRead(notes.first);
      expect(container.read(unreadNotificationsCountProvider), 1);
      await container.read(notificationsProvider.notifier).markAllRead();
      expect(container.read(unreadNotificationsCountProvider), 0);
    });
  });
}
