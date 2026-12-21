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
import '../../courses/presentation/creator_courses_body.dart';
import '../../courses/presentation/widgets/course_form_sheet.dart';
import '../domain/dashboard_models.dart';
import 'dashboard_providers.dart';
import 'widgets/notifications_bell_button.dart';
import 'widgets/plan_upgrade_sheet.dart';

/// Creator Studio Dashboard matching the Stitch Hero Header + Floating Nav Pill.
class CreatorDashboardPlaceholderScreen extends ConsumerWidget {
  const CreatorDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final analytics = ref.watch(creatorAnalyticsProvider).valueOrNull ??
        CreatorAnalytics.empty;
    final courses = ref.watch(creatorCoursesProvider).valueOrNull ?? const [];

    return Scaffold(
      extendBody: true,
      body: Column(
        children: [
          StudioHeroHeader(
            subtitle:
                'Assalam-o-Alaikum, ${profile?.displayName ?? 'Creator'}',
            title: 'Creator Studio',
            actions: [
              const ThemeToggleButton(onHeroSurface: true),
              const NotificationsBellButton(
                notificationsRoute:
                    '${AppRoutes.creatorDashboard}/notifications',
                onHeroSurface: true,
              ),
              StudioCircleIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Refresh studio',
                onHeroSurface: true,
                onTap: () async {
                  try {
                    await Future.wait([
                      ref
                          .read(authControllerProvider.notifier)
                          .refreshProfile(),
                      ref.read(creatorCoursesProvider.notifier).refresh(),
                      ref.read(creatorAnalyticsProvider.notifier).refresh(),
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
            child: CreatorCoursesBody(),
          ),
        ],
      ),
      bottomNavigationBar: FloatingCoralNavBar(
        currentIndex: 0,
        items: [
          FloatingNavItem(
            label: 'Studio',
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            onTap: () {},
          ),
          FloatingNavItem(
            label: 'Builder',
            icon: Icons.video_library_outlined,
            activeIcon: Icons.video_library_rounded,
            onTap: () async {
              if (courses.isNotEmpty) {
                context.push(
                  '${AppRoutes.creatorDashboard}/course/${courses.first.id}',
                );
              } else {
                final created = await showCourseFormSheet(context);
                if (created != null) {
                  ref.invalidate(creatorAnalyticsProvider);
                }
              }
            },
          ),
          FloatingNavItem(
            label: 'AI Studio',
            icon: Icons.auto_fix_high_outlined,
            activeIcon: Icons.auto_fix_high_rounded,
            onTap: () =>
                context.push('${AppRoutes.creatorDashboard}/ai-studio'),
          ),
          FloatingNavItem(
            label: 'Inbox',
            icon: Icons.inbox_outlined,
            activeIcon: Icons.inbox_rounded,
            badgeCount: analytics.pendingInboxCount,
            onTap: () => context.push('${AppRoutes.creatorDashboard}/inbox'),
          ),
        ],
      ),
    );
  }
}

/// Convenience helper for opening plan upgrade from any Creator screen.
void openCreatorPlanUpgrade(BuildContext context) {
  showPlanUpgradeSheet(context);
}
