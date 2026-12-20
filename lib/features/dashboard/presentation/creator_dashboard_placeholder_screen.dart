import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../courses/presentation/creator_courses_body.dart';
import '../../courses/presentation/widgets/course_form_sheet.dart';
import 'dashboard_providers.dart';
import 'widgets/notifications_bell_button.dart';

/// Creator Dashboard housing analytics, AI Studio/Inbox shortcuts & courses.
class CreatorDashboardPlaceholderScreen extends ConsumerWidget {
  const CreatorDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Creator Studio'),
        actions: [
          const NotificationsBellButton(
            notificationsRoute: '${AppRoutes.creatorDashboard}/notifications',
          ),
          IconButton(
            tooltip: 'Refresh studio',
            onPressed: () async {
              try {
                await Future.wait([
                  ref.read(authControllerProvider.notifier).refreshProfile(),
                  ref.read(creatorCoursesProvider.notifier).refresh(),
                  ref.read(creatorAnalyticsProvider.notifier).refresh(),
                  ref.read(notificationsProvider.notifier).refresh(),
                ]);
              } catch (error) {
                if (!context.mounted) return;
                final message = error is AppException
                    ? error.message
                    : 'Refresh failed. Check your internet connection.';
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(message),
                    backgroundColor: AppColors.error.withValues(alpha: 0.92),
                  ),
                );
              }
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.amber,
        foregroundColor: const Color(0xFF1A1205),
        onPressed: () async {
          final created = await showCourseFormSheet(context);
          if (created != null) {
            ref.invalidate(creatorAnalyticsProvider);
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Course'),
      ),
      body: const SafeArea(
        child: CreatorCoursesBody(),
      ),
    );
  }
}
