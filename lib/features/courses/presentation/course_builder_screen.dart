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
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../dashboard/presentation/widgets/plan_upgrade_sheet.dart';
import '../domain/course_aggregates.dart';
import '../domain/lesson.dart';
import '../domain/module.dart';
import 'courses_providers.dart';
import 'widgets/course_form_sheet.dart';
import 'widgets/lesson_form_sheet.dart';

/// Creator Course Builder: manages Modules, Lessons, media uploads & transcripts.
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

  String get courseId => widget.courseId;

  Future<void> _runCourseBuilderAgent(Lesson lesson) async {
    if ((lesson.transcript?.trim().length ?? 0) < 30) {
      _showError(
        context,
        'Add a transcript (at least 30 characters) to "${lesson.title}" before running the Course Builder Agent.',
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
      _showError(context, error.message);
    } catch (_) {
      if (!mounted) return;
      _showError(context, 'Course Builder Agent failed. Please try again.');
    } finally {
      if (mounted) setState(() => _runningAgentLessonId = null);
    }
  }

  Future<void> _showModuleDialog(
    BuildContext context,
    WidgetRef ref, {
    Module? existingModule,
  }) async {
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
              decoration: const InputDecoration(
                labelText: 'Module title',
                hintText: 'e.g. Module 1: Freelance Positioning',
              ),
              validator: (value) {
                if ((value?.trim() ?? '').length < 2) {
                  return 'Enter a module title.';
                }
                return null;
              },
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
                  Navigator.of(context).pop(controller.text.trim());
                }
              },
              child: Text(existingModule == null ? 'Add' : 'Save'),
            ),
          ],
        );
      },
    );

    if (confirmedTitle == null || confirmedTitle.isEmpty) return;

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
    }
  }

  Future<void> _confirmDeleteModule(
    BuildContext context,
    WidgetRef ref,
    Module module,
  ) async {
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

  Future<void> _confirmDeleteLesson(
    BuildContext context,
    WidgetRef ref,
    Lesson lesson,
  ) async {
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error.withValues(alpha: 0.92),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(courseDetailProvider(courseId));
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Course Builder'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(courseDetailProvider(courseId).notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: detailAsync.hasValue
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.amber,
              foregroundColor: const Color(0xFF1A1205),
              onPressed: () => _showModuleDialog(context, ref),
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('Add Module'),
            )
          : null,
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.amber),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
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
        ),
        data: (detail) => _buildContent(context, ref, detail),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    CourseDetail detail,
  ) {
    final course = detail.course;
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.amber,
      onRefresh: () =>
          ref.read(courseDetailProvider(courseId).notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
        children: [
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
                            Text(course.title, style: textTheme.titleLarge),
                            const SizedBox(height: 6),
                            Text(
                              course.description.isEmpty
                                  ? 'No description yet.'
                                  : course.description,
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit course details',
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: Icon(
                          course.isPublished
                              ? Icons.public_rounded
                              : Icons.lock_outline_rounded,
                          size: 16,
                          color: course.isPublished
                              ? AppColors.success
                              : AppColors.textMuted,
                        ),
                        label: Text(course.isPublished ? 'Published' : 'Draft'),
                      ),
                      Chip(
                        avatar: const Icon(
                          Icons.payments_outlined,
                          size: 16,
                          color: AppColors.amber,
                        ),
                        label: Text(
                          course.isFree ? 'Free' : 'PKR ${course.pricePkr}',
                        ),
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.copy_rounded,
                          size: 15,
                          color: AppColors.coral,
                        ),
                        label: Text('Code: ${course.inviteCode}'),
                        onPressed: () async {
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
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Curriculum (${detail.modules.length} modules • ${detail.totalLessonCount} lessons)',
                style: textTheme.titleMedium,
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
                    const Icon(
                      Icons.view_list_rounded,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No modules yet',
                      style: textTheme.titleMedium,
                    ),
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
            for (final entry in detail.modules) ...[
              _ModuleCard(
                courseId: courseId,
                entry: entry,
                runningAgentLessonId: _runningAgentLessonId,
                onRenameModule: () => _showModuleDialog(
                  context,
                  ref,
                  existingModule: entry.module,
                ),
                onDeleteModule: () =>
                    _confirmDeleteModule(context, ref, entry.module),
                onAddLesson: () => showLessonFormSheet(
                  context,
                  courseId: courseId,
                  moduleId: entry.module.id,
                ),
                onEditLesson: (lesson) => showLessonFormSheet(
                  context,
                  courseId: courseId,
                  moduleId: entry.module.id,
                  existingLesson: lesson,
                ),
                onDeleteLesson: (lesson) =>
                    _confirmDeleteLesson(context, ref, lesson),
                onRunCourseBuilder: _runCourseBuilderAgent,
              ),
              const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.courseId,
    required this.entry,
    required this.runningAgentLessonId,
    required this.onRenameModule,
    required this.onDeleteModule,
    required this.onAddLesson,
    required this.onEditLesson,
    required this.onDeleteLesson,
    required this.onRunCourseBuilder,
  });

  final String courseId;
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${entry.module.orderIndex}',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.amber,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.module.title,
                    style: textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Rename module',
                  iconSize: 20,
                  onPressed: onRenameModule,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete module',
                  iconSize: 20,
                  onPressed: onDeleteModule,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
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
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              lesson.hasVideo
                                  ? Icons.play_circle_fill_rounded
                                  : Icons.video_call_outlined,
                              color: lesson.hasVideo
                                  ? AppColors.amber
                                  : AppColors.textMuted,
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(lesson.title,
                                      style: textTheme.titleSmall),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        lesson.formattedDuration,
                                        style: textTheme.bodySmall,
                                      ),
                                      Text(
                                        lesson.isPublished
                                            ? '• Published'
                                            : '• Draft',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: lesson.isPublished
                                              ? AppColors.success
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                      if (lesson.transcript?.trim().isNotEmpty ==
                                          true)
                                        Text(
                                          '• Transcript Ready',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.aiViolet,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit lesson',
                              iconSize: 20,
                              onPressed: () => onEditLesson(lesson),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Delete lesson',
                              iconSize: 20,
                              onPressed: () => onDeleteLesson(lesson),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ActionChip(
                            avatar: runningAgentLessonId == lesson.id
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.aiViolet,
                                    ),
                                  )
                                : const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: AppColors.aiViolet,
                                  ),
                            label: Text(
                              runningAgentLessonId == lesson.id
                                  ? 'Running Course Builder Agent...'
                                  : 'Run Course Builder Agent',
                            ),
                            onPressed: runningAgentLessonId != null
                                ? null
                                : () => onRunCourseBuilder(lesson),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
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
