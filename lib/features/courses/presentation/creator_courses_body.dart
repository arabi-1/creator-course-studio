import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../agents/presentation/ai_service_providers.dart';
import '../../agents/presentation/approval_inbox_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../dashboard/presentation/widgets/plan_upgrade_sheet.dart';
import '../domain/course.dart';
import 'courses_providers.dart';
import 'widgets/course_form_sheet.dart';

/// Main Creator Studio body rendered inside the Creator Dashboard:
/// Analytics, Quota Bars, Plan Upgrade, AI Studio / Inbox / Engagement shortcuts,
/// and the Creator's course list.
class CreatorCoursesBody extends ConsumerStatefulWidget {
  const CreatorCoursesBody({super.key});

  @override
  ConsumerState<CreatorCoursesBody> createState() => _CreatorCoursesBodyState();
}

class _CreatorCoursesBodyState extends ConsumerState<CreatorCoursesBody> {
  bool _isRunningEngagement = false;

  Future<void> _confirmDelete(Course course) async {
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
      ref.invalidate(creatorAnalyticsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${course.title}".')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    }
  }

  Future<void> _togglePublish(Course course) async {
    try {
      final updated =
          await ref.read(creatorCoursesProvider.notifier).togglePublish(course);
      ref.invalidate(creatorAnalyticsProvider);
      if (!mounted) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    }
  }

  Future<void> _runEngagementAgent(List<Course> courses) async {
    if (courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a course first to run the Engagement Agent.'),
        ),
      );
      return;
    }

    Course? selectedCourse = courses.length == 1 ? courses.first : null;
    if (selectedCourse == null) {
      selectedCourse = await showDialog<Course>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Run Engagement Agent'),
          children: [
            for (final course in courses)
              SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(course),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(course.title),
                ),
              ),
          ],
        ),
      );
    }

    if (selectedCourse == null || !mounted) return;

    setState(() => _isRunningEngagement = true);
    try {
      final result =
          await ref.read(agentsRepositoryProvider).runEngagementScan(
                courseId: selectedCourse.id,
              );

      await ref.read(authControllerProvider.notifier).refreshProfile();
      ref.invalidate(approvalInboxProvider);
      ref.invalidate(creatorAnalyticsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(
            'Engagement digest queued (${result.stats.inactiveCount} inactive, '
            '${result.stats.strugglingCount} struggling). Review in Approval Inbox!',
          ),
          action: SnackBarAction(
            label: 'Open Inbox',
            textColor: AppColors.amber,
            onPressed: () =>
                context.push('${AppRoutes.creatorDashboard}/inbox'),
          ),
        ),
      );
    } on QuotaExceededException catch (error) {
      if (!mounted) return;
      showQuotaExceededSnackBar(context, error.message);
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Engagement Agent failed. Please try again.'),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    } finally {
      if (mounted) setState(() => _isRunningEngagement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final coursesAsync = ref.watch(creatorCoursesProvider);
    final analytics =
        ref.watch(creatorAnalyticsProvider).valueOrNull ??
            CreatorAnalytics.empty;
    final textTheme = Theme.of(context).textTheme;

    final courses = coursesAsync.valueOrNull ?? const <Course>[];
    final plan = profile?.plan ?? SubscriptionPlan.free;
    final aiUsed = profile?.aiGenerationsUsed ?? 0;
    final aiLimit = plan.maxAiGenerationsPerMonth;
    final tutorUsed = profile?.tutorQuestionsUsed ?? 0;
    final tutorLimit = plan.maxTutorQuestionsPerMonth;

    return RefreshIndicator(
      color: AppColors.amber,
      onRefresh: () => Future.wait([
        ref.read(authControllerProvider.notifier).refreshProfile(),
        ref.read(creatorCoursesProvider.notifier).refresh(),
        ref.read(creatorAnalyticsProvider.notifier).refresh(),
        ref.read(notificationsProvider.notifier).refresh(),
      ]),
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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Chip(
                      avatar: const Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: AppColors.amber,
                      ),
                      label: Text('CREATOR • ${plan.label.toUpperCase()} PLAN'),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.upgrade_rounded,
                        size: 16,
                        color: AppColors.coral,
                      ),
                      label: const Text('Upgrade Plan'),
                      onPressed: () => showPlanUpgradeSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Assalam-o-Alaikum, ${profile?.displayName ?? 'Creator'}',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(profile?.email ?? '', style: textTheme.bodyMedium),
                const SizedBox(height: 16),
                _QuotaProgressRow(
                  label: 'AI Lesson Generations',
                  used: aiUsed,
                  limit: aiLimit,
                  color: AppColors.aiViolet,
                ),
                const SizedBox(height: 10),
                _QuotaProgressRow(
                  label: 'AI Tutor Questions',
                  used: tutorUsed,
                  limit: tutorLimit,
                  color: AppColors.amber,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _AnalyticsCard(
                  icon: Icons.people_outline_rounded,
                  color: AppColors.info,
                  label: 'Enrollments',
                  value: '${analytics.totalEnrollments}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AnalyticsCard(
                  icon: Icons.payments_outlined,
                  color: AppColors.success,
                  label: 'Revenue (PKR)',
                  value: '${analytics.totalRevenuePkr}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _AnalyticsCard(
                  icon: Icons.public_rounded,
                  color: AppColors.amber,
                  label: 'Published',
                  value: '${analytics.publishedCourses}/${analytics.totalCourses}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AnalyticsCard(
                  icon: Icons.inbox_rounded,
                  color: AppColors.coral,
                  label: 'Pending Inbox',
                  value: '${analytics.pendingInboxCount}',
                  onTap: () =>
                      context.push('${AppRoutes.creatorDashboard}/inbox'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('AI Studio & Agents', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.aiViolet.withValues(alpha: 0.2),
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () =>
                    context.push('${AppRoutes.creatorDashboard}/ai-studio'),
                icon: const Icon(
                  Icons.auto_fix_high_rounded,
                  size: 18,
                  color: AppColors.aiViolet,
                ),
                label: const Text('AI Studio'),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.coral.withValues(alpha: 0.18),
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () =>
                    context.push('${AppRoutes.creatorDashboard}/inbox'),
                icon: Badge(
                  isLabelVisible: analytics.pendingInboxCount > 0,
                  backgroundColor: AppColors.coral,
                  label: Text('${analytics.pendingInboxCount}'),
                  child: const Icon(
                    Icons.inbox_rounded,
                    size: 18,
                    color: AppColors.coral,
                  ),
                ),
                label: const Text('Approval Inbox'),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amber.withValues(alpha: 0.16),
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: _isRunningEngagement
                    ? null
                    : () => _runEngagementAgent(courses),
                icon: _isRunningEngagement
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.amber,
                        ),
                      )
                    : const Icon(
                        Icons.campaign_rounded,
                        size: 18,
                        color: AppColors.amber,
                      ),
                label: Text(
                  _isRunningEngagement
                      ? 'Scanning Cohort...'
                      : 'Run Engagement Agent',
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Your Courses', style: textTheme.titleLarge),
              TextButton.icon(
                onPressed: () async {
                  final created = await showCourseFormSheet(context);
                  if (created != null) {
                    ref.invalidate(creatorAnalyticsProvider);
                  }
                },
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
            data: (courseList) {
              if (courseList.isEmpty) {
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
                          onPressed: () async {
                            final created = await showCourseFormSheet(context);
                            if (created != null) {
                              ref.invalidate(creatorAnalyticsProvider);
                            }
                          },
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
                  for (final course in courseList) ...[
                    _CreatorCourseCard(
                      course: course,
                      onOpenBuilder: () => context.push(
                        '${AppRoutes.creatorDashboard}/course/${course.id}',
                      ),
                      onEdit: () async {
                        final updated = await showCourseFormSheet(
                          context,
                          existingCourse: course,
                        );
                        if (updated != null) {
                          ref.invalidate(creatorAnalyticsProvider);
                        }
                      },
                      onDelete: () => _confirmDelete(course),
                      onTogglePublish: () => _togglePublish(course),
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

class _QuotaProgressRow extends StatelessWidget {
  const _QuotaProgressRow({
    required this.label,
    required this.used,
    required this.limit,
    required this.color,
  });

  final String label;
  final int used;
  final int limit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    final isNearLimit = ratio >= 0.85;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(
              '$used / $limit',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isNearLimit ? AppColors.error : color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: AppColors.surface.withValues(alpha: 0.75),
            color: isNearLimit ? AppColors.error : color,
          ),
        ),
      ],
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      label,
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
