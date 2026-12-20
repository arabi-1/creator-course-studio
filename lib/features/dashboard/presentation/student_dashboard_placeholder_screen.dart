import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';

/// Phase 1 placeholder dashboard for authenticated Students.
class StudentDashboardPlaceholderScreen extends ConsumerWidget {
  const StudentDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Learning'),
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: () async {
              try {
                await ref
                    .read(authControllerProvider.notifier)
                    .refreshProfile();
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.coral.withValues(alpha: 0.16),
                    AppColors.aiViolet.withValues(alpha: 0.14),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: AppColors.coral.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Chip(
                    avatar: Icon(
                      Icons.school_rounded,
                      size: 16,
                      color: AppColors.coral,
                    ),
                    label: Text('STUDENT WORKSPACE'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Welcome, ${profile?.displayName ?? 'Student'}',
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile?.email ?? '',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'AI Tutor Questions Used: ${profile?.tutorQuestionsUsed ?? 0} / ${profile?.plan.maxTutorQuestionsPerMonth ?? 50}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.amber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Student Features (Upcoming Phases)',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            const _StudentFeatureTile(
              icon: Icons.qr_code_rounded,
              color: AppColors.amber,
              title: 'Enroll with Invite Code',
              subtitle: 'Join courses via invite code with simulated PKR checkout (Phase 2)',
            ),
            const SizedBox(height: 12),
            const _StudentFeatureTile(
              icon: Icons.play_circle_outline_rounded,
              color: AppColors.coral,
              title: 'Video Player & Saved Progress',
              subtitle: 'Resume playback seamlessly across modules & lessons (Phase 2)',
            ),
            const SizedBox(height: 12),
            const _StudentFeatureTile(
              icon: Icons.psychology_alt_rounded,
              color: AppColors.aiViolet,
              title: 'Transcript-Grounded AI Tutor & Quizzes',
              subtitle: 'Ask questions grounded in lesson transcripts with citations (Phase 4)',
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentFeatureTile extends StatelessWidget {
  const _StudentFeatureTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
