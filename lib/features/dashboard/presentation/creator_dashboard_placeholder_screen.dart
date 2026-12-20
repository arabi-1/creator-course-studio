import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../courses/presentation/creator_courses_body.dart';
import '../../courses/presentation/widgets/course_form_sheet.dart';

/// Creator Dashboard housing the Creator's course studio & management tools.
class CreatorDashboardPlaceholderScreen extends ConsumerWidget {
  const CreatorDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Creator Studio'),
        actions: [
          IconButton(
            tooltip: 'Refresh courses',
            onPressed: () async {
              try {
                await Future.wait([
                  ref.read(authControllerProvider.notifier).refreshProfile(),
                  ref.read(creatorCoursesProvider.notifier).refresh(),
                ]);
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Refresh failed: $error')),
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
        onPressed: () => showCourseFormSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Course'),
      ),
      body: const SafeArea(
        child: CreatorCoursesBody(),
      ),
    );
  }
}
