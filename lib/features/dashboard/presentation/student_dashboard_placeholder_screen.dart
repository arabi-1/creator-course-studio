import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/floating_coral_nav_bar.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../courses/presentation/student_learning_body.dart';
import '../../courses/presentation/widgets/enroll_by_code_dialog.dart';
import 'dashboard_providers.dart';
import 'widgets/notifications_bell_button.dart';

/// Student Dashboard matching the Stitch Hero Header + Floating Coral Nav Pill.
class StudentDashboardPlaceholderScreen extends ConsumerWidget {
  const StudentDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final enrolled =
        ref.watch(studentEnrolledCoursesProvider).valueOrNull ?? const [];
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final initialLetter = (profile?.displayName.trim().isNotEmpty == true)
        ? profile!.displayName.trim()[0].toUpperCase()
        : 'S';

    return Scaffold(
      extendBody: true,
      body: Column(
        children: [
          StudioHeroHeader(
            leading: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initialLetter,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.onPrimary,
                    ),
              ),
            ),
            title: 'My Learning',
            subtitle: '${profile?.displayName ?? 'Student'} • Student',
            actions: [
              const ThemeToggleButton(onHeroSurface: true),
              const NotificationsBellButton(
                notificationsRoute:
                    '${AppRoutes.studentDashboard}/notifications',
                onHeroSurface: true,
              ),
              StudioCircleIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Refresh courses',
                onHeroSurface: true,
                onTap: () async {
                  try {
                    await Future.wait([
                      ref
                          .read(authControllerProvider.notifier)
                          .refreshProfile(),
                      ref
                          .read(studentEnrolledCoursesProvider.notifier)
                          .refresh(),
                      ref.read(notificationsProvider.notifier).refresh(),
                    ]);
                  } catch (error) {
                    if (!context.mounted) return;
                    final colors = context.studioColors;
                    final message = error is AppException
                        ? error.message
                        : 'Refresh failed. Check your internet connection.';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          message,
                          style: TextStyle(color: colors.onErrorSurface),
                        ),
                        backgroundColor: colors.errorSurface,
                      ),
                    );
                  }
                },
              ),
              StudioCircleIconButton(
                icon: Icons.logout_rounded,
                tooltip: 'Sign out',
                onHeroSurface: true,
                onTap: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
              ),
            ],
          ),
          const Expanded(
            child: StudentLearningBody(),
          ),
        ],
      ),
      bottomNavigationBar: FloatingCoralNavBar(
        currentIndex: 0,
        items: [
          FloatingNavItem(
            label: 'Learn',
            icon: Icons.school_outlined,
            activeIcon: Icons.school_rounded,
            onTap: () {},
          ),
          FloatingNavItem(
            label: 'Player',
            icon: Icons.play_circle_outline_rounded,
            activeIcon: Icons.play_circle_rounded,
            onTap: () {
              if (enrolled.isNotEmpty) {
                context.push(
                  '${AppRoutes.studentDashboard}/course/${enrolled.first.course.id}',
                );
              } else {
                showEnrollByCodeFlow(context, ref);
              }
            },
          ),
          FloatingNavItem(
            label: 'AI Tutor',
            icon: Icons.smart_toy_outlined,
            activeIcon: Icons.smart_toy_rounded,
            onTap: () {
              if (enrolled.isNotEmpty) {
                context.push(
                  '${AppRoutes.studentDashboard}/course/${enrolled.first.course.id}/tutor',
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enroll in a course first to chat with its AI Tutor.',
                    ),
                  ),
                );
              }
            },
          ),
          FloatingNavItem(
            label: 'Alerts',
            icon: Icons.notifications_outlined,
            activeIcon: Icons.notifications_rounded,
            badgeCount: unreadCount,
            onTap: () =>
                context.push('${AppRoutes.studentDashboard}/notifications'),
          ),
        ],
      ),
    );
  }
}
