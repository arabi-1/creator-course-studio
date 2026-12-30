import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_dashboard_placeholder_screen.dart';
import '../../features/agents/presentation/ai_tutor_screen.dart';
import '../../features/agents/presentation/approval_inbox_screen.dart';
import '../../features/agents/presentation/quiz_taker_screen.dart';
import '../../features/ai_studio/presentation/ai_studio_screen.dart';
import '../../features/auth/domain/user_profile.dart';
import '../../features/auth/domain/user_role.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/suspended_screen.dart';
import '../../features/courses/presentation/course_builder_screen.dart';
import '../../features/courses/presentation/course_player_screen.dart';
import '../../features/dashboard/presentation/creator_dashboard_placeholder_screen.dart';
import '../../features/dashboard/presentation/notifications_screen.dart';
import '../../features/dashboard/presentation/student_dashboard_placeholder_screen.dart';
import '../constants/app_constants.dart';
import '../widgets/studio_ui_components.dart';

/// Bridges Riverpod auth state changes into [GoRouter.refreshListenable] so
/// the router evaluates redirects without being recreated.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    _subscription = ref.listen<AsyncValue<UserProfile?>>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AsyncValue<UserProfile?>> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) {
      final profile = ref.read(authControllerProvider).valueOrNull;
      final fallback = profile?.role.homeRoute ?? AppRoutes.login;
      return Scaffold(
        body: SafeArea(
          child: ResourceNotFoundView(
            title: 'Page not found',
            message: 'The link you opened is invalid or no longer available.',
            onGoBack: () => context.go(fallback),
          ),
        ),
      );
    },
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isLoading) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final profile = authState.valueOrNull;
      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.signup;

      if (profile == null) {
        return isAuthRoute ? null : AppRoutes.login;
      }

      if (profile.isSuspended) {
        return location == AppRoutes.suspended ? null : AppRoutes.suspended;
      }

      final targetHome = profile.role.homeRoute;

      if (isAuthRoute ||
          location == AppRoutes.splash ||
          location == AppRoutes.suspended) {
        return targetHome;
      }

      // Enforce strict role boundaries on top-level dashboards.
      if (location.startsWith(AppRoutes.creatorDashboard) &&
          profile.role != UserRole.creator) {
        return targetHome;
      }
      if (location.startsWith(AppRoutes.studentDashboard) &&
          profile.role != UserRole.student) {
        return targetHome;
      }
      if (location.startsWith(AppRoutes.adminDashboard) &&
          profile.role != UserRole.admin) {
        return targetHome;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.suspended,
        builder: (context, state) => const SuspendedScreen(),
      ),
      GoRoute(
        path: AppRoutes.creatorDashboard,
        builder: (context, state) => const CreatorDashboardPlaceholderScreen(),
        routes: [
          GoRoute(
            path: 'course/:courseId',
            builder: (context, state) => CourseBuilderScreen(
              courseId: state.pathParameters['courseId']!,
            ),
          ),
          GoRoute(
            path: 'ai-studio',
            builder: (context, state) => const AiStudioScreen(),
          ),
          GoRoute(
            path: 'inbox',
            builder: (context, state) => const ApprovalInboxScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.studentDashboard,
        builder: (context, state) => const StudentDashboardPlaceholderScreen(),
        routes: [
          GoRoute(
            path: 'course/:courseId',
            builder: (context, state) => CoursePlayerScreen(
              courseId: state.pathParameters['courseId']!,
            ),
            routes: [
              GoRoute(
                path: 'tutor',
                builder: (context, state) => AiTutorScreen(
                  courseId: state.pathParameters['courseId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'lesson/:lessonId/quiz',
            builder: (context, state) => QuizTakerScreen(
              lessonId: state.pathParameters['lessonId']!,
            ),
          ),
          GoRoute(
            path: 'notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.adminDashboard,
        builder: (context, state) => const AdminDashboardPlaceholderScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
