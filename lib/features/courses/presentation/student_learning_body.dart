import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/course_aggregates.dart';
import 'courses_providers.dart';
import 'widgets/enroll_by_code_dialog.dart';

/// Main Student "My Learning" body matching Stitch: Welcome + AI Tutor Quota Card,
/// prominent Enroll by Code pill CTA, and 16:9 thumbnail enrolled course cards.
class StudentLearningBody extends ConsumerWidget {
  const StudentLearningBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final enrolledAsync = ref.watch(studentEnrolledCoursesProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    final tutorUsed = profile?.tutorQuestionsUsed ?? 0;
    final tutorLimit = profile?.plan.maxTutorQuestionsPerMonth ?? 50;
    final tutorRemaining = (tutorLimit - tutorUsed).clamp(0, tutorLimit);
    final tutorRatio =
        tutorLimit <= 0 ? 0.0 : (tutorRemaining / tutorLimit).clamp(0.0, 1.0);
    final itemsCount = enrolledAsync.valueOrNull?.length ?? 0;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => Future.wait([
        ref.read(authControllerProvider.notifier).refreshProfile(),
        ref.read(studentEnrolledCoursesProvider.notifier).refresh(),
      ]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // Stitch Welcome Card with AI Tutor Quota
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${profile?.displayName ?? 'Student'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              profile?.email ?? 'Keep your learning streak going.',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const StudioPillBadge(
                        label: 'AI Tutor',
                        variant: StudioBadgeVariant.ai,
                        icon: Icons.smart_toy_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Monthly AI Tutor Quota',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$tutorRemaining / $tutorLimit left',
                        style: textTheme.labelSmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    child: LinearProgressIndicator(
                      value: tutorRatio,
                      minHeight: 8,
                      backgroundColor: colors.surfaceElevated,
                      color: AppColors.aiViolet,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Prominent Stitch Coral Pill CTA
          ElevatedButton.icon(
            onPressed: () => showEnrollByCodeFlow(context, ref),
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
            label: const Text('Enroll by Code'),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: Text(
                  'Enrolled Courses',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$itemsCount active',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...enrolledAsync.when<List<Widget>>(
            loading: () => const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
            ],
            error: (error, _) => [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.onErrorSurface,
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
            ],
            data: (items) {
              if (items.isEmpty) {
                return [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: colors.coralSurface,
                              borderRadius: BorderRadius.circular(AppRadii.md),
                            ),
                            child: Icon(
                              Icons.play_lesson_outlined,
                              color: colors.onCoralSurface,
                              size: 26,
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
                            icon: const Icon(Icons.qr_code_rounded, size: 18),
                            label: const Text('Enroll by Invite Code'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ];
              }

              return [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EnrolledCourseCard(
                      item: item,
                      onOpenPlayer: () => context.push(
                        '${AppRoutes.studentDashboard}/course/${item.course.id}',
                      ),
                    ),
                  ),
              ];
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
    final colors = context.studioColors;
    final course = item.course;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenPlayer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 16:9 Rounded Thumbnail (Stitch Student My Learning spec)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: Container(
                    color: colors.surfaceElevated,
                    child: course.thumbnailUrl?.trim().isNotEmpty == true
                        ? Image.network(
                            course.thumbnailUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Center(
                              child: Icon(
                                Icons.play_circle_filled_rounded,
                                color: AppColors.primary,
                                size: 42,
                              ),
                            ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.play_circle_filled_rounded,
                              color: AppColors.primary,
                              size: 42,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      course.title,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${item.completionPercent}%',
                    style: textTheme.labelMedium?.copyWith(
                      color: item.completionPercent == 100
                          ? colors.onSuccessSurface
                          : colors.onCoralSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Lesson ${item.completedLessons} of ${item.totalLessons} • '
                '${item.enrollment.amountPaidPkr > 0 ? 'PKR ${item.enrollment.amountPaidPkr}' : 'Free'}',
                style: textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.full),
                child: LinearProgressIndicator(
                  value: item.completionRatio,
                  minHeight: 8,
                  backgroundColor: colors.surfaceElevated,
                  color: item.completionPercent == 100
                      ? AppColors.success
                      : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
