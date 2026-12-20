import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/course_aggregates.dart';
import 'courses_providers.dart';
import 'widgets/enroll_by_code_dialog.dart';

/// Main Student "My Learning" body displaying enrolled courses, progress bars,
/// and invite-code enrollment.
class StudentLearningBody extends ConsumerWidget {
  const StudentLearningBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final enrolledAsync = ref.watch(studentEnrolledCoursesProvider);
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.amber,
      onRefresh: () =>
          ref.read(studentEnrolledCoursesProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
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
                Text(profile?.email ?? '', style: textTheme.bodyMedium),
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
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Enrolled Courses', style: textTheme.titleLarge),
              TextButton.icon(
                onPressed: () => showEnrollByCodeFlow(context, ref),
                icon: const Icon(Icons.qr_code_rounded, size: 18),
                label: const Text('Enroll by Code'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          enrolledAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.amber),
              ),
            ),
            error: (error, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 36,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      error is AppException
                          ? error.message
                          : 'Could not load your enrolled courses.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref
                          .read(studentEnrolledCoursesProvider.notifier)
                          .refresh(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.coral.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.play_lesson_outlined,
                            color: AppColors.coral,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No enrolled courses yet',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Enter a creator invite code (such as PKAI2026) to enroll and start watching lessons.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => showEnrollByCodeFlow(context, ref),
                          icon: const Icon(Icons.qr_code_rounded),
                          label: const Text('Enroll by Invite Code'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (final item in items) ...[
                    _EnrolledCourseCard(
                      item: item,
                      onOpenPlayer: () => context.push(
                        '${AppRoutes.studentDashboard}/course/${item.course.id}',
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EnrolledCourseCard extends StatelessWidget {
  const _EnrolledCourseCard({
    required this.item,
    required this.onOpenPlayer,
  });

  final EnrolledCourseItem item;
  final VoidCallback onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final course = item.course;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenPlayer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: AppColors.surfaceElevated,
                      child: course.thumbnailUrl?.trim().isNotEmpty == true
                          ? Image.network(
                              course.thumbnailUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.play_circle_fill_rounded,
                                color: AppColors.coral,
                                size: 32,
                              ),
                            )
                          : const Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppColors.coral,
                              size: 32,
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.title,
                          style: textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          course.description,
                          style: textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${item.completedLessons} of ${item.totalLessons} lessons completed',
                    style: textTheme.bodySmall,
                  ),
                  Text(
                    '${item.completionPercent}%',
                    style: textTheme.titleSmall?.copyWith(
                      color: item.completionPercent == 100
                          ? AppColors.success
                          : AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: item.completionRatio,
                  minHeight: 7,
                  backgroundColor: AppColors.surfaceHighlight,
                  color: item.completionPercent == 100
                      ? AppColors.success
                      : AppColors.amber,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.enrollment.amountPaidPkr > 0
                        ? 'Paid PKR ${item.enrollment.amountPaidPkr}'
                        : 'Free Enrollment',
                    style: textTheme.bodySmall,
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.completedLessons > 0
                            ? 'Continue Learning'
                            : 'Start Course',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.amber,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.amber,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
