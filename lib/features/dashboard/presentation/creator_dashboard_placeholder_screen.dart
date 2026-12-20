import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';

/// Phase 1 placeholder dashboard for authenticated Creators.
class CreatorDashboardPlaceholderScreen extends ConsumerWidget {
  const CreatorDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Creator Studio'),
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
                    AppColors.amber.withValues(alpha: 0.16),
                    AppColors.coral.withValues(alpha: 0.12),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: AppColors.amber.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Chip(
                        avatar: const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: AppColors.amber,
                        ),
                        label: Text(
                          'CREATOR • ${(profile?.plan.label ?? 'Free').toUpperCase()} PLAN',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Assalam-o-Alaikum, ${profile?.displayName ?? 'Creator'}',
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile?.email ?? '',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _MetricPill(
                        label: 'AI Generations',
                        value:
                            '${profile?.aiGenerationsUsed ?? 0} / ${profile?.plan.maxAiGenerationsPerMonth ?? 3}',
                        color: AppColors.aiViolet,
                      ),
                      const SizedBox(width: 10),
                      _MetricPill(
                        label: 'Course Limit',
                        value: profile?.plan.maxCourses?.toString() ?? 'Unlimited',
                        color: AppColors.amber,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Studio Modules (Upcoming Phases)',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            const _PlaceholderFeatureCard(
              icon: Icons.video_library_rounded,
              accent: AppColors.amber,
              title: 'Courses & Video Lessons',
              subtitle: 'Create courses, upload videos & manage invite codes (Phase 2)',
            ),
            const SizedBox(height: 12),
            const _PlaceholderFeatureCard(
              icon: Icons.auto_fix_high_rounded,
              accent: AppColors.aiViolet,
              title: 'Generative AI Studio',
              subtitle: 'Draft outlines, lesson summaries, quizzes & promos (Phase 3–4)',
            ),
            const SizedBox(height: 12),
            const _PlaceholderFeatureCard(
              icon: Icons.inbox_rounded,
              accent: AppColors.coral,
              title: 'Human-in-the-Loop Approval Inbox',
              subtitle: 'Review, edit & approve AI agent drafts before publishing (Phase 4)',
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 2),
            Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderFeatureCard extends StatelessWidget {
  const _PlaceholderFeatureCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color accent;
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
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent),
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
