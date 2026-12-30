import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/widgets/floating_coral_nav_bar.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../agents/presentation/ai_service_providers.dart';
import '../../agents/presentation/approval_inbox_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../dashboard/presentation/widgets/plan_upgrade_sheet.dart';
import '../domain/course_aggregates.dart';
import '../domain/lesson.dart';
import '../domain/module.dart';
import 'courses_providers.dart';
import 'widgets/course_form_sheet.dart';
import 'widgets/lesson_form_sheet.dart';

/// Creator Course Builder matching Stitch: Course Header Card, collapsible Module
/// Accordions with coral play icons, AI Builder trigger, and Floating Coral Nav.
class CourseBuilderScreen extends ConsumerStatefulWidget {
  const CourseBuilderScreen({
    super.key,
    required this.courseId,
  });

  final String courseId;

  @override
  ConsumerState<CourseBuilderScreen> createState() =>
      _CourseBuilderScreenState();
}

class _CourseBuilderScreenState extends ConsumerState<CourseBuilderScreen> {
  String? _runningAgentLessonId;
  bool _isSavingModule = false;

  String get courseId => widget.courseId;

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.creatorDashboard);
    }
  }

  Future<void> _runCourseBuilderAgent(Lesson lesson) async {
    if (_runningAgentLessonId != null) return;
    final cleanTranscript =
        InputValidators.sanitizeText(lesson.transcript, collapseNewlines: false);
    if (cleanTranscript.length < 30 ||
        !InputValidators.hasMeaningfulText(cleanTranscript, minAlphanumeric: 10)) {
      _showError(
        context,
        'Add a meaningful transcript (at least 30 characters) to "${lesson.title}" before running the Course Builder Agent.',
      );
      return;
    }

    setState(() => _runningAgentLessonId = lesson.id);
    try {
      final result = await ref.read(agentsRepositoryProvider).runCourseBuilder(
            lessonId: lesson.id,
            transcript: lesson.transcript,
          );

      await ref.read(authControllerProvider.notifier).refreshProfile();
      ref.invalidate(approvalInboxProvider);
      ref.invalidate(creatorAnalyticsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(
            'Indexed ${result.chunksIndexed} chunks & drafted summary + quiz in Approval Inbox!',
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
      _showError(context, error.message);
    } catch (_) {
      if (!mounted) return;
      _showError(context, 'Course Builder Agent failed. Please try again.');
    } finally {
      if (mounted) setState(() => _runningAgentLessonId = null);
    }
  }

  Future<void> _showModuleDialog(
    BuildContext context, {
    Module? existingModule,
  }) async {
    if (_isSavingModule) return;
    final controller = TextEditingController(text: existingModule?.title ?? '');
    final formKey = GlobalKey<FormState>();

    final confirmedTitle = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(existingModule == null ? 'Add Module' : 'Rename Module'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: InputValidators.standardTextFormatters(
                maxLength: 100,
              ),
              decoration: const InputDecoration(
                labelText: 'Module title',
                hintText: 'e.g. Module 1: Freelance Positioning',
              ),
              validator: (value) => InputValidators.validateTitle(
                value,
                fieldLabel: 'module title',
                minLength: 3,
                maxLength: 100,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(context).pop(
                    InputValidators.sanitizeText(controller.text),
                  );
                }
              },
              child: Text(existingModule == null ? 'Add' : 'Save'),
            ),
          ],
        );
      },
    );

    if (confirmedTitle == null || confirmedTitle.isEmpty) return;

    setState(() => _isSavingModule = true);
    try {
      final notifier = ref.read(courseDetailProvider(courseId).notifier);
      if (existingModule == null) {
        await notifier.addModule(title: confirmedTitle);
      } else {
        await notifier.renameModule(
          moduleId: existingModule.id,
          title: confirmedTitle,
        );
      }
    } on AppException catch (error) {
      if (!context.mounted) return;
      _showError(context, error.message);
    } catch (_) {
      if (!context.mounted) return;
      _showError(context, 'Could not save module.');
    } finally {
      if (mounted) setState(() => _isSavingModule = false);
    }
  }

  Future<void> _confirmDeleteModule(BuildContext context, Module module) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Module?'),
        content: Text(
          'Delete "${module.title}" and all lessons inside it? This cannot be undone.',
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
      await ref
          .read(courseDetailProvider(courseId).notifier)
          .deleteModule(module.id);
    } on AppException catch (error) {
      if (!context.mounted) return;
      _showError(context, error.message);
    }
  }

  Future<void> _confirmDeleteLesson(BuildContext context, Lesson lesson) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Lesson?'),
        content: Text('Remove "${lesson.title}" permanently?'),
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
      await ref
          .read(courseDetailProvider(courseId).notifier)
          .deleteLesson(lesson.id);
    } on AppException catch (error) {
      if (!context.mounted) return;
      _showError(context, error.message);
    }
  }

  void _showError(BuildContext context, String message) {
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
    final isRouteIdValid = InputValidators.isValidRouteId(courseId);
    final detailAsync = isRouteIdValid
        ? ref.watch(courseDetailProvider(courseId))
        : AsyncValue<CourseDetail>.error(
            const NotFoundException('Invalid or malformed course link.'),
            StackTrace.empty,
          );
    final analytics = ref.watch(creatorAnalyticsProvider).valueOrNull ??
        CreatorAnalytics.empty;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text('Course Builder'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.outline),
        ),
        actions: [
          if (isRouteIdValid)
            IconButton(
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(courseDetailProvider(courseId).notifier).refresh(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, _) {
          if (!isRouteIdValid ||
              error is NotFoundException ||
              error is StateError) {
            return ResourceNotFoundView(
              title: 'Course not found',
              message:
                  'This course link is invalid or the course no longer exists.',
              onGoBack: _navigateBack,
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: colors.onErrorSurface,
                    size: 44,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    error is AppException
                        ? error.message
                        : 'Failed to load course details.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => ref
                        .read(courseDetailProvider(courseId).notifier)
                        .refresh(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (detail) => _buildContent(context, detail),
      ),
      bottomNavigationBar: FloatingCoralNavBar(
        currentIndex: 1,
        items: [
          FloatingNavItem(
            label: 'Studio',
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            onTap: () => context.go(AppRoutes.creatorDashboard),
          ),
          FloatingNavItem(
            label: 'Builder',
            icon: Icons.video_library_outlined,
            activeIcon: Icons.video_library_rounded,
            onTap: () {},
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

  Widget _buildContent(BuildContext context, CourseDetail detail) {
    final course = detail.course;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          ref.read(courseDetailProvider(courseId).notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // Stitch Course Header Card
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
                              course.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${detail.modules.length} modules • ${detail.totalLessonCount} lessons',
                              style: textTheme.bodySmall?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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
                      IconButton(
                        tooltip: 'Edit course details',
                        iconSize: 20,
                        onPressed: () async {
                          final updated = await showCourseFormSheet(
                            context,
                            existingCourse: course,
                          );
                          if (updated != null) {
                            ref.invalidate(courseDetailProvider(courseId));
                          }
                        },
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Price', style: textTheme.labelSmall),
                              const SizedBox(height: 2),
                              Text(
                                course.isFree
                                    ? 'Free'
                                    : 'PKR ${course.pricePkr}',
                                style: textTheme.headlineSmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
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
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceElevated,
                              borderRadius: BorderRadius.circular(AppRadii.md),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Invite Code', style: textTheme.labelSmall),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        course.inviteCode,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelLarge?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.content_copy_rounded,
                                      size: 14,
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Add Module primary pill button
          ElevatedButton.icon(
            onPressed: () => _showModuleDialog(context),
            icon: const Icon(Icons.create_new_folder_outlined, size: 18),
            label: const Text('Add Module'),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Modules & Lessons', style: textTheme.headlineSmall),
              const StudioPillBadge(
                label: 'AI Indexed',
                variant: StudioBadgeVariant.ai,
                icon: Icons.auto_awesome_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (detail.modules.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.view_list_rounded,
                      size: 40,
                      color: colors.onSurfaceMuted,
                    ),
                    const SizedBox(height: 12),
                    Text('No modules yet', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Tap "Add Module" to structure your course, then upload video lessons and transcripts.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < detail.modules.length; i++) ...[
              _ModuleAccordionCard(
                initiallyExpanded: i == 0,
                entry: detail.modules[i],
                runningAgentLessonId: _runningAgentLessonId,
                onRenameModule: () => _showModuleDialog(
                  context,
                  existingModule: detail.modules[i].module,
                ),
                onDeleteModule: () =>
                    _confirmDeleteModule(context, detail.modules[i].module),
                onAddLesson: () => showLessonFormSheet(
                  context,
                  courseId: courseId,
                  moduleId: detail.modules[i].module.id,
                ),
                onEditLesson: (lesson) => showLessonFormSheet(
                  context,
                  courseId: courseId,
                  moduleId: detail.modules[i].module.id,
                  existingLesson: lesson,
                ),
                onDeleteLesson: (lesson) =>
                    _confirmDeleteLesson(context, lesson),
                onRunCourseBuilder: _runCourseBuilderAgent,
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _ModuleAccordionCard extends StatelessWidget {
  const _ModuleAccordionCard({
    required this.initiallyExpanded,
    required this.entry,
    required this.runningAgentLessonId,
    required this.onRenameModule,
    required this.onDeleteModule,
    required this.onAddLesson,
    required this.onEditLesson,
    required this.onDeleteLesson,
    required this.onRunCourseBuilder,
  });

  final bool initiallyExpanded;
  final ModuleWithLessons entry;
  final String? runningAgentLessonId;
  final VoidCallback onRenameModule;
  final VoidCallback onDeleteModule;
  final VoidCallback onAddLesson;
  final ValueChanged<Lesson> onEditLesson;
  final ValueChanged<Lesson> onDeleteLesson;
  final ValueChanged<Lesson> onRunCourseBuilder;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Text(
            entry.module.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
          subtitle: Text(
            '${entry.lessons.length} ${entry.lessons.length == 1 ? 'lesson' : 'lessons'}',
            style: textTheme.bodySmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Rename module',
                iconSize: 18,
                onPressed: onRenameModule,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete module',
                iconSize: 18,
                onPressed: onDeleteModule,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
              ),
              const Icon(Icons.expand_more_rounded),
            ],
          ),
          children: [
            Divider(color: colors.outline),
            const SizedBox(height: 10),
            if (entry.lessons.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No lessons in this module yet.',
                  style: textTheme.bodySmall,
                ),
              )
            else
              for (final lesson in entry.lessons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              lesson.hasVideo
                                  ? Icons.play_circle_filled_rounded
                                  : Icons.video_call_outlined,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lesson.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.labelMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${lesson.formattedDuration} • '
                                    '${lesson.transcript?.trim().isNotEmpty == true ? 'Transcript OK' : 'No transcript'}',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            StudioPillBadge(
                              label: lesson.isPublished ? 'Ready' : 'Draft',
                              variant: lesson.isPublished
                                  ? StudioBadgeVariant.success
                                  : StudioBadgeVariant.coral,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InkWell(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.full),
                              onTap: runningAgentLessonId != null
                                  ? null
                                  : () => onRunCourseBuilder(lesson),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.aiSurface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.full),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (runningAgentLessonId == lesson.id)
                                      SizedBox(
                                        width: 13,
                                        height: 13,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: colors.onAiSurface,
                                        ),
                                      )
                                    else
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 14,
                                        color: colors.onAiSurface,
                                      ),
                                    const SizedBox(width: 5),
                                    Text(
                                      runningAgentLessonId == lesson.id
                                          ? 'Running Agent...'
                                          : 'Run Course Builder Agent',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: colors.onAiSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit lesson',
                              visualDensity: VisualDensity.compact,
                              iconSize: 18,
                              onPressed: () => onEditLesson(lesson),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Delete lesson',
                              visualDensity: VisualDensity.compact,
                              iconSize: 18,
                              onPressed: () => onDeleteLesson(lesson),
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
            const SizedBox(height: 4),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 42),
              ),
              onPressed: onAddLesson,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Lesson'),
            ),
          ],
        ),
      ),
    );
  }
}
