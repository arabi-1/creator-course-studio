import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/course.dart';
import 'courses_providers.dart';
import 'widgets/course_form_sheet.dart';

/// Main Creator Studio course management body rendered inside the Creator Dashboard.
class CreatorCoursesBody extends ConsumerWidget {
  const CreatorCoursesBody({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Course course,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course?'),
        content: Text(
          'Permanently delete "${course.title}" along with all its modules and lessons?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 42),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(creatorCoursesProvider.notifier).deleteCourse(course.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${course.title}".')),
      );
    } on AppException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    }
  }

  Future<void> _togglePublish(
    BuildContext context,
    WidgetRef ref,
    Course course,
  ) async {
    try {
      final updated =
          await ref.read(creatorCoursesProvider.notifier).togglePublish(course);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.isPublished
                ? '"${updated.title}" is now published! Share code ${updated.inviteCode}.'
                : '"${updated.title}" moved to draft.',
          ),
        ),
      );
    } on AppException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final coursesAsync = ref.watch(creatorCoursesProvider);
    final textTheme = Theme.of(context).textTheme;
    final courseCount = coursesAsync.valueOrNull?.length ?? 0;
    final maxCourses = profile?.plan.maxCourses;

    return RefreshIndicator(
      color: AppColors.amber,
      onRefresh: () => ref.read(creatorCoursesProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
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
                const SizedBox(height: 12),
                Text(
                  'Assalam-o-Alaikum, ${profile?.displayName ?? 'Creator'}',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(profile?.email ?? '', style: textTheme.bodyMedium),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _QuotaTile(
                      label: 'Courses',
                      value: maxCourses == null
                          ? '$courseCount / Unlimited'
                          : '$courseCount / $maxCourses',
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 10),
                    _QuotaTile(
                      label: 'Student Cap',
                      value: '${profile?.plan.maxStudents ?? 25} max',
                      color: AppColors.coral,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Your Courses', style: textTheme.titleLarge),
              TextButton.icon(
                onPressed: () => showCourseFormSheet(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New Course'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          coursesAsync.when(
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
                          : 'Could not load your courses.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref
                          .read(creatorCoursesProvider.notifier)
                          .refresh(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
            data: (courses) {
              if (courses.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.video_library_outlined,
                            color: AppColors.amber,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Create your first course',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Turn your raw video lessons into a structured course with an instant student invite code.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => showCourseFormSheet(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Create Course'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (final course in courses) ...[
                    _CreatorCourseCard(
                      course: course,
                      onOpenBuilder: () => context.push(
                        '${AppRoutes.creatorDashboard}/course/${course.id}',
                      ),
                      onEdit: () => showCourseFormSheet(
                        context,
                        existingCourse: course,
                      ),
                      onDelete: () => _confirmDelete(context, ref, course),
                      onTogglePublish: () =>
                          _togglePublish(context, ref, course),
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

class _CreatorCourseCard extends StatelessWidget {
  const _CreatorCourseCard({
    required this.course,
    required this.onOpenBuilder,
    required this.onEdit,
    required this.onDelete,
    required this.onTogglePublish,
  });

  final Course course;
  final VoidCallback onOpenBuilder;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTogglePublish;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenBuilder,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CourseThumb(url: course.thumbnailUrl),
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
                        const SizedBox(height: 8),
                        Text(
                          course.isFree ? 'Free' : 'PKR ${course.pricePkr}',
                          style: textTheme.titleSmall?.copyWith(
                            color: AppColors.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: course.inviteCode),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Invite code ${course.inviteCode} copied!',
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.copy_rounded,
                            size: 14,
                            color: AppColors.coral,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            course.inviteCode,
                            style: textTheme.labelLarge?.copyWith(
                              fontSize: 12,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: course.isPublished,
                        activeThumbColor: AppColors.amber,
                        onChanged: (_) => onTogglePublish(),
                      ),
                      Text(
                        course.isPublished ? 'Published' : 'Draft',
                        style: textTheme.bodySmall?.copyWith(
                          color: course.isPublished
                              ? AppColors.success
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      onPressed: onOpenBuilder,
                      icon: const Icon(Icons.layers_outlined, size: 17),
                      label: const Text('Modules & Lessons'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Edit course',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Delete course',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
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

class _CourseThumb extends StatelessWidget {
  const _CourseThumb({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final hasUrl = url != null && url!.trim().isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        width: 72,
        height: 72,
        color: AppColors.surfaceElevated,
        child: hasUrl
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.play_lesson_rounded,
                  color: AppColors.amber,
                  size: 30,
                ),
              )
            : const Icon(
                Icons.play_lesson_rounded,
                color: AppColors.amber,
                size: 30,
              ),
      ),
    );
  }
}

class _QuotaTile extends StatelessWidget {
  const _QuotaTile({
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
