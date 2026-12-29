import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/router/app_router.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedRoleAuthRepo implements AuthRepository {
  _FixedRoleAuthRepo(this._profile);
  final UserProfile? _profile;

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();
  @override
  String? get currentUserId => _profile?.id;
  @override
  Future<UserProfile?> getCurrentProfile() async => _profile;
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

UserProfile _profileFor(UserRole role, {bool suspended = false}) {
  return UserProfile(
    id: 'sec-${role.value}',
    fullName: 'Security ${role.label}',
    email: '${role.value}@lessonspool.pk',
    role: role,
    plan: SubscriptionPlan.free,
    aiGenerationsUsed: 0,
    tutorQuestionsUsed: 0,
    isSuspended: suspended,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

void main() {
  group('RBAC & GoRouter Unauthorized Route Guards', () {
    testWidgets(
        'Unauthenticated visitor is blocked from all Creator, Student, and Admin routes',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FixedRoleAuthRepo(null)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CreatorCourseStudioApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);
      for (final protectedPath in const [
        '/creator',
        '/creator/course/c-1',
        '/creator/ai-studio',
        '/creator/inbox',
        '/student',
        '/student/course/c-1',
        '/student/course/c-1/tutor',
        '/admin',
      ]) {
        router.go(protectedPath);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.login,
          reason: 'Unauthenticated access to $protectedPath must redirect to /login',
        );
      }
    });

    testWidgets(
        'Authenticated Student cannot access Creator Studio, Approval Inbox, or Admin Panel',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FixedRoleAuthRepo(_profileFor(UserRole.student)),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CreatorCourseStudioApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);
      for (final forbidden in const [
        '/creator',
        '/creator/inbox',
        '/creator/ai-studio',
        '/admin',
      ]) {
        router.go(forbidden);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.studentDashboard,
          reason: 'Student access to $forbidden must bounce to /student',
        );
      }
    });

    testWidgets(
        'Authenticated Creator cannot access Admin Moderation Panel or Student Dashboard',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FixedRoleAuthRepo(_profileFor(UserRole.creator)),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CreatorCourseStudioApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);
      for (final forbidden in const ['/admin', '/student']) {
        router.go(forbidden);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.creatorDashboard,
        );
      }
    });

    testWidgets(
        'Suspended user is isolated to /suspended regardless of target route',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FixedRoleAuthRepo(
              _profileFor(UserRole.creator, suspended: true),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CreatorCourseStudioApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);
      for (final path in const ['/creator', '/student', '/admin', '/login']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.suspended,
        );
      }
    });
  });
}
