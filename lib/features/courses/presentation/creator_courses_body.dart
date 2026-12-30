import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../agents/presentation/ai_service_providers.dart';
import '../../agents/presentation/approval_inbox_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../dashboard/presentation/widgets/plan_upgrade_sheet.dart';
import '../domain/course.dart';
import 'courses_providers.dart';
import 'widgets/course_form_sheet.dart';

/// Main Creator Studio body matching the Stitch 2x2 KPIs, Quotas, CTA, and Courses cards.
class CreatorCoursesBody extends ConsumerStatefulWidget {
  const CreatorCoursesBody({super.key});

  @override
  ConsumerState<CreatorCoursesBody> createState() => _CreatorCoursesBodyState();
}

class _CreatorCoursesBodyState extends ConsumerState<CreatorCoursesBody> {
  bool _isRunningEngagement = false;
  final Set<String> _togglingCourseIds = <String>{};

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
      _showError(error.message);
    }
  }

  Future<void> _togglePublish(Course course) async {
    if (_togglingCourseIds.contains(course.id)) return;
    setState(() => _togglingCourseIds.add(course.id));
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
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _togglingCourseIds.remove(course.id));
    }
  }

  Future<void> _runEngagementAgent(List<Course> courses) async {
    if (_isRunningEngagement) return;
    if (courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a course first to run the Engagement Agent.'),
        ),
      );
      return;
    }

    Course? selectedCourse = courses.length == 1 ? courses.first : null;
    selectedCourse ??= await showDialog<Course>(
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
            textColor: AppColors.primary,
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
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Engagement Agent failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isRunningEngagement = false);
    }
  }

  void _showError(String message) {
    final colors = context.studioColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: colors.onErrorSurface)),
        backgroundColor: colors.errorSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final coursesAsync = ref.watch(creatorCoursesProvider);
    final analytics = ref.watch(creatorAnalyticsProvider).valueOrNull ??
        CreatorAnalytics.empty;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    final courses = coursesAsync.valueOrNull ?? const <Course>[];
    final plan = profile?.plan ?? SubscriptionPlan.free;
    final aiUsed = profile?.aiGenerationsUsed ?? 0;
    final aiLimit = plan.maxAiGenerationsPerMonth;
    final tutorUsed = profile?.tutorQuestionsUsed ?? 0;
    final tutorLimit = plan.maxTutorQuestionsPerMonth;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => Future.wait([
        ref.read(authControllerProvider.notifier).refreshProfile(),
        ref.read(creatorCoursesProvider.notifier).refresh(),
        ref.read(creatorAnalyticsProvider.notifier).refresh(),
        ref.read(notificationsProvider.notifier).refresh(),
      ]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // 2x2 Stitch KPI Grid
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  label: 'Enrollments',
                  value: '${analytics.totalEnrollments}',
                  caption: 'Active learners',
                  captionColor: colors.onSuccessSurface,
                  trailing: const Icon(
                    Icons.group_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiCard(
                  label: 'Revenue PKR',
                  value: _formatNumber(analytics.totalRevenuePkr),
                  caption: 'Simulated payouts',
                  captionColor: colors.onSurfaceMuted,
                  trailing: Icon(
                    Icons.payments_rounded,
                    size: 18,
                    color: colors.onCoralSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  label: 'Published',
                  value: '${analytics.publishedCourses}',
                  caption:
                      '${(analytics.totalCourses - analytics.publishedCourses).clamp(0, 999)} in draft',
                  captionColor: colors.onSurfaceMuted,
                  trailing: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: colors.onSuccessSurface,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiCard(
                  label: 'Pending Inbox',
                  value: '${analytics.pendingInboxCount}',
                  caption: 'AI drafts ready',
                  captionColor: colors.onAiSurface,
                  onTap: () =>
                      context.push('${AppRoutes.creatorDashboard}/inbox'),
                  trailing: Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${analytics.pendingInboxCount}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.onPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Studio Quotas Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Studio Quotas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.full),
                          onTap: () => showPlanUpgradeSheet(context),
                          child: StudioPillBadge(
                            label: '${plan.label} Plan • Upgrade',
                            variant: StudioBadgeVariant.coral,
                            icon: Icons.workspace_premium_rounded,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _QuotaProgressRow(
                    label: 'AI Agent & Studio Runs',
                    used: aiUsed,
                    limit: aiLimit,
                    barColor: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  _QuotaProgressRow(
                    label: 'AI Tutor Questions',
                    used: tutorUsed,
                    limit: tutorLimit,
                    barColor: AppColors.aiViolet,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Stitch Primary Full-Pill CTA: Run Engagement Agent
          ElevatedButton.icon(
            onPressed: _isRunningEngagement
                ? null
                : () => _runEngagementAgent(courses),
            icon: _isRunningEngagement
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.onPrimary,
                    ),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 19),
            label: Text(
              _isRunningEngagement
                  ? 'Scanning Cohort...'
                  : 'Run Engagement Agent',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push('${AppRoutes.creatorDashboard}/ai-studio'),
                  icon: Icon(
                    Icons.auto_fix_high_rounded,
                    size: 17,
                    color: colors.onAiSurface,
                  ),
                  label: const Text('AI Studio'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final created = await showCourseFormSheet(context);
                    if (created != null) {
                      ref.invalidate(creatorAnalyticsProvider);
                    }
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New Course'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Your Courses Section Header
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your Courses',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${courses.length} total',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...coursesAsync.when<List<Widget>>(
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
            ],
            data: (courseList) {
              if (courseList.isEmpty) {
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
                              Icons.video_library_outlined,
                              color: colors.onCoralSurface,
                              size: 26,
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
                  ),
                ];
              }

              return [
                for (final course in courseList)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CreatorCourseCard(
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
                  ),
              ];
            },
          ),
        ],
      ),
    );
  }

  String _formatNumber(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.captionColor,
    required this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final String caption;
  final Color captionColor;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  trailing,
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: captionColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuotaProgressRow extends StatelessWidget {
  const _QuotaProgressRow({
    required this.label,
    required this.used,
    required this.limit,
    required this.barColor,
  });

  final String label;
  final int used;
  final int limit;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;
    final textTheme = Theme.of(context).textTheme;
    final ratio = limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    final isNearLimit = ratio >= 0.85;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: colors.onSurface),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$used / $limit',
              style: textTheme.labelSmall?.copyWith(
                color: isNearLimit ? AppColors.error : colors.onSurfaceMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: colors.surfaceElevated,
            color: isNearLimit ? AppColors.error : barColor,
          ),
        ),
      ],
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
    final colors = context.studioColors;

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
                  const SizedBox(width: 12),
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
                          course.isFree ? 'Free Course' : 'PKR ${course.pricePkr}',
                          style: textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StudioPillBadge(
                    label: course.isPublished ? 'Published' : 'Draft',
                    variant: course.isPublished
                        ? StudioBadgeVariant.success
                        : StudioBadgeVariant.neutral,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Code: ', style: textTheme.bodySmall),
                  Text(
                    course.inviteCode,
                    style: textTheme.labelMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.md),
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
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        border: Border.all(color: colors.outline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.content_copy_rounded,
                            size: 13,
                            color: colors.onSurface,
                          ),
                          const SizedBox(width: 5),
                          Text('Copy', style: textTheme.labelSmall?.copyWith(
                            color: colors.onSurface,
                          )),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: onOpenBuilder,
                      icon: const Icon(Icons.layers_outlined, size: 16),
                      label: const Text(
                        'Modules & Lessons',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Switch(
                    value: course.isPublished,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) => onTogglePublish(),
                  ),
                  IconButton(
                    tooltip: 'Edit course',
                    visualDensity: VisualDensity.compact,
                    iconSize: 20,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Delete course',
                    visualDensity: VisualDensity.compact,
                    iconSize: 20,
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
    final colors = context.studioColors;
    final hasUrl = url != null && url!.trim().isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: colors.coralSurface,
          border: Border.all(color: colors.outline),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: hasUrl
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.play_lesson_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              )
            : const Icon(
                Icons.play_lesson_rounded,
                color: AppColors.primary,
                size: 24,
              ),
      ),
    );
  }
}
