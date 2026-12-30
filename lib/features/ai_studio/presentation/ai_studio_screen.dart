import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/widgets/floating_coral_nav_bar.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../agents/presentation/ai_service_providers.dart';
import '../../agents/presentation/approval_inbox_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/domain/lesson.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../courses/presentation/widgets/course_form_sheet.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../dashboard/presentation/widgets/plan_upgrade_sheet.dart';
import '../domain/ai_studio_models.dart';

/// Creator Generative AI Studio screen (`/creator/ai-studio`).
class AiStudioScreen extends ConsumerStatefulWidget {
  const AiStudioScreen({super.key});

  @override
  ConsumerState<AiStudioScreen> createState() => _AiStudioScreenState();
}

class _AiStudioScreenState extends ConsumerState<AiStudioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _inputController = TextEditingController();

  String? _selectedCourseId;
  String? _selectedLessonId;
  GenAiStudioMode _selectedMode = GenAiStudioMode.outline;

  bool _isGenerating = false;
  String? _quotaWarning;
  GenAiStudioResult? _lastResult;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_isGenerating) return;
    final courseId = _selectedCourseId;

    if (courseId == null) {
      _showSnack('Please select a course first.', isError: true);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final input = InputValidators.sanitizeText(
      _inputController.text,
      collapseNewlines: false,
    );

    setState(() {
      _isGenerating = true;
      _quotaWarning = null;
    });

    try {
      final result = await ref.read(aiStudioRepositoryProvider).generateDraft(
            mode: _selectedMode,
            courseId: courseId,
            lessonId: _selectedLessonId,
            topicOrTranscript: input,
          );

      await ref.read(authControllerProvider.notifier).refreshProfile();
      ref.invalidate(approvalInboxProvider);
      ref.invalidate(creatorAnalyticsProvider);

      if (!mounted) return;
      setState(() => _lastResult = result);
      _showSnack(
        'Draft generated & queued in Approval Inbox for your review!',
      );
    } on QuotaExceededException catch (error) {
      if (!mounted) return;
      setState(() => _quotaWarning = error.message);
      showQuotaExceededSnackBar(context, error.message);
    } on AppException catch (error) {
      if (!mounted) return;
      _showSnack(error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showSnack('AI generation failed. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    final colors = context.studioColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? colors.onErrorSurface : colors.onHeroSurface,
          ),
        ),
        backgroundColor: isError ? colors.errorSurface : colors.heroSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coursesAsync = ref.watch(creatorCoursesProvider);
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final analytics = ref.watch(creatorAnalyticsProvider).valueOrNull ??
        CreatorAnalytics.empty;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    final courses = coursesAsync.valueOrNull ?? const [];
    if (_selectedCourseId == null && courses.isNotEmpty) {
      _selectedCourseId = courses.first.id;
    }

    final courseDetailAsync = _selectedCourseId != null
        ? ref.watch(courseDetailProvider(_selectedCourseId!))
        : null;
    final lessons =
        courseDetailAsync?.valueOrNull?.allLessons ?? const <Lesson>[];

    Lesson? selectedLesson;
    if (_selectedLessonId != null) {
      for (final lesson in lessons) {
        if (lesson.id == _selectedLessonId) {
          selectedLesson = lesson;
          break;
        }
      }
    }

    final aiUsed = profile?.aiGenerationsUsed ?? 0;
    final aiLimit = profile?.plan.maxAiGenerationsPerMonth ?? 3;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text('Generative AI Studio'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.outline),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          children: [
            Card(
              color: colors.aiSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.aiViolet.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: Icon(
                        Icons.auto_fix_high_rounded,
                        color: colors.onAiSurface,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gemini 2.5 Studio',
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.onAiSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Quota: $aiUsed / $aiLimit runs (${profile?.plan.label ?? 'Free'} plan). All outputs queue in Approval Inbox.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onAiSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_quotaWarning != null) ...[
              const SizedBox(height: 12),
              Card(
                color: colors.coralSurface,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: colors.onCoralSurface,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _quotaWarning!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onCoralSurface,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => showPlanUpgradeSheet(context),
                        child: const Text('Upgrade'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (coursesAsync.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (coursesAsync.hasError)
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
                        coursesAsync.error is AppException
                            ? (coursesAsync.error as AppException).message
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
              )
            else if (courses.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        'Create at least one course before running Generative AI Studio.',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final created = await showCourseFormSheet(context);
                          if (created != null) {
                            ref.invalidate(creatorAnalyticsProvider);
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Create Course'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '1. Target Course & Optional Lesson',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCourseId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Course',
                          prefixIcon: Icon(Icons.video_library_outlined),
                        ),
                        items: [
                          for (final course in courses)
                            DropdownMenuItem(
                              value: course.id,
                              child: Text(
                                course.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _isGenerating
                            ? null
                            : (value) {
                                setState(() {
                                  _selectedCourseId = value;
                                  _selectedLessonId = null;
                                });
                              },
                      ),
                      if (lessons.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String?>(
                          initialValue: _selectedLessonId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Lesson (optional)',
                            prefixIcon: Icon(Icons.play_lesson_outlined),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Course-level (no specific lesson)'),
                            ),
                            for (final lesson in lessons)
                              DropdownMenuItem<String?>(
                                value: lesson.id,
                                child: Text(
                                  lesson.title,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _isGenerating
                              ? null
                              : (value) =>
                                  setState(() => _selectedLessonId = value),
                        ),
                      ],
                      if (selectedLesson?.transcript?.trim().isNotEmpty ==
                          true) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ActionChip(
                            avatar: Icon(
                              Icons.description_outlined,
                              size: 16,
                              color: colors.onAiSurface,
                            ),
                            label: const Text('Load Lesson Transcript'),
                            onPressed: _isGenerating
                                ? null
                                : () {
                                    _inputController.text =
                                        selectedLesson!.transcript!.trim();
                                  },
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        '2. Choose Generation Mode',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final mode in GenAiStudioMode.values)
                            ChoiceChip(
                              label: Text(mode.label),
                              selected: _selectedMode == mode,
                              selectedColor: colors.aiSurface,
                              labelStyle: TextStyle(
                                color: _selectedMode == mode
                                    ? colors.onAiSurface
                                    : colors.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: _isGenerating
                                  ? null
                                  : (_) =>
                                      setState(() => _selectedMode = mode),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '3. Topic Brief or Lesson Transcript',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      Form(
                        key: _formKey,
                        child: TextFormField(
                          controller: _inputController,
                          enabled: !_isGenerating,
                          maxLines: 5,
                          inputFormatters:
                              InputValidators.standardTextFormatters(
                            maxLength: 10000,
                            singleLine: false,
                          ),
                          validator: (value) =>
                              InputValidators.validateTranscript(
                            value,
                            fieldLabel: 'topic brief or transcript',
                            minLength: 10,
                            maxLength: 10000,
                            required: true,
                          ),
                          decoration: InputDecoration(
                            hintText: switch (_selectedMode) {
                              GenAiStudioMode.outline =>
                                'Describe your course topic, target Pakistani audience, and outcomes...',
                              GenAiStudioMode.summary =>
                                'Paste the lesson transcript or key talking points to summarize...',
                              GenAiStudioMode.quiz =>
                                'Paste the lesson transcript to generate 3-5 MCQs...',
                              GenAiStudioMode.promoCaption =>
                                'Describe the course hook, PKR price, and invite code to craft social copy...',
                            },
                            alignLabelWithHint: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _isGenerating ? null : _generate,
                        icon: _isGenerating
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
                          _isGenerating
                              ? 'Generating ${_selectedMode.label}...'
                              : 'Generate ${_selectedMode.label}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_lastResult != null) ...[
              const SizedBox(height: 16),
              _GeneratedDraftCard(
                result: _lastResult!,
                onOpenInbox: () =>
                    context.push('${AppRoutes.creatorDashboard}/inbox'),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: FloatingCoralNavBar(
        currentIndex: 2,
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
            onTap: () async {
              if (courses.isNotEmpty) {
                context.push(
                  '${AppRoutes.creatorDashboard}/course/${courses.first.id}',
                );
              } else {
                final created = await showCourseFormSheet(context);
                if (created != null) {
                  ref.invalidate(creatorAnalyticsProvider);
                }
              }
            },
          ),
          FloatingNavItem(
            label: 'AI Studio',
            icon: Icons.auto_fix_high_outlined,
            activeIcon: Icons.auto_fix_high_rounded,
            onTap: () {},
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
}

class _GeneratedDraftCard extends StatelessWidget {
  const _GeneratedDraftCard({
    required this.result,
    required this.onOpenInbox,
  });

  final GenAiStudioResult result;
  final VoidCallback onOpenInbox;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final prettyJson = const JsonEncoder.withIndent('  ').convert(result.draft);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: colors.onSuccessSurface,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Draft Ready (${result.mode.label})',
                    style: textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy draft JSON',
                  iconSize: 19,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: prettyJson));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Draft copied to clipboard.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: colors.outline),
              ),
              child: SelectableText(
                _formatDraftReadable(result),
                style: textTheme.bodyMedium?.copyWith(color: colors.onSurface),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onOpenInbox,
              icon: const Icon(Icons.inbox_rounded, size: 18),
              label: const Text('Review & Approve in Approval Inbox'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDraftReadable(GenAiStudioResult result) {
    final draft = result.draft;
    switch (result.mode) {
      case GenAiStudioMode.summary:
        final headline = draft['headline'] ?? '';
        final summary = draft['summary'] ?? '';
        final takeaways = (draft['key_takeaways'] as List<dynamic>?)
                ?.map((e) => '• $e')
                .join('\n') ??
            '';
        return '$headline\n\n$summary${takeaways.isNotEmpty ? '\n\nKey Takeaways:\n$takeaways' : ''}';
      case GenAiStudioMode.promoCaption:
        final hook = draft['hook'] ?? '';
        final caption = draft['caption'] ?? '';
        final cta = draft['cta'] ?? '';
        final tags = (draft['hashtags'] as List<dynamic>?)?.join(' ') ?? '';
        return '$hook\n\n$caption\n\n$cta\n$tags'.trim();
      case GenAiStudioMode.quiz:
        final questions = (draft['questions'] as List<dynamic>?) ?? const [];
        if (questions.isEmpty) {
          return const JsonEncoder.withIndent('  ').convert(draft);
        }
        return questions.asMap().entries.map((entry) {
          final q = entry.value as Map;
          final opts = (q['options'] as List<dynamic>? ?? const [])
              .asMap()
              .entries
              .map((o) => '   ${String.fromCharCode(65 + o.key)}. ${o.value}')
              .join('\n');
          return 'Q${entry.key + 1}. ${q['question']}\n$opts';
        }).join('\n\n');
      case GenAiStudioMode.outline:
        final modules = (draft['modules'] as List<dynamic>?) ?? const [];
        if (modules.isEmpty) {
          return const JsonEncoder.withIndent('  ').convert(draft);
        }
        return modules.map((m) {
          final mod = m as Map;
          final lessons = (mod['lessons'] as List<dynamic>? ?? const [])
              .map((l) => '  • ${(l as Map)['title']}: ${l['objective'] ?? ''}')
              .join('\n');
          return '${mod['title']}\n$lessons';
        }).join('\n\n');
    }
  }
}
