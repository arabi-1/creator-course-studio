import 'dart:convert';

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
import '../../courses/domain/lesson.dart';
import '../../courses/presentation/courses_providers.dart';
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
    final courseId = _selectedCourseId;
    final input = _inputController.text.trim();

    if (courseId == null) {
      _showSnack('Please select a course first.', isError: true);
      return;
    }
    if (input.length < 10) {
      _showSnack(
        'Enter a topic or lesson transcript (at least 10 characters).',
        isError: true,
      );
      return;
    }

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

      // Sync quota bars & Approval Inbox badge immediately.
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AppColors.error.withValues(alpha: 0.92)
            : AppColors.surfaceElevated,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coursesAsync = ref.watch(creatorCoursesProvider);
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final textTheme = Theme.of(context).textTheme;

    final courses = coursesAsync.valueOrNull ?? const [];
    if (_selectedCourseId == null && courses.isNotEmpty) {
      _selectedCourseId = courses.first.id;
    }

    final courseDetailAsync = _selectedCourseId != null
        ? ref.watch(courseDetailProvider(_selectedCourseId!))
        : null;
    final lessons = courseDetailAsync?.valueOrNull?.allLessons ?? const <Lesson>[];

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
      appBar: AppBar(
        title: const Text('Generative AI Studio'),
        actions: [
          TextButton.icon(
            onPressed: () =>
                context.push('${AppRoutes.creatorDashboard}/inbox'),
            icon: const Icon(Icons.inbox_rounded, size: 18),
            label: const Text('Inbox'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.aiViolet.withValues(alpha: 0.2),
                    AppColors.amber.withValues(alpha: 0.12),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: AppColors.aiViolet.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.aiViolet.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.auto_fix_high_rounded,
                      color: AppColors.aiViolet,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gemini 2.5 Studio', style: textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          'AI Quota: $aiUsed / $aiLimit used this month (${profile?.plan.label ?? 'Free'} plan). All outputs queue in Approval Inbox first.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_quotaWarning != null) ...[
              const SizedBox(height: 14),
              Card(
                color: AppColors.warning.withValues(alpha: 0.12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  side: BorderSide(
                    color: AppColors.warning.withValues(alpha: 0.45),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _quotaWarning!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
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
            const SizedBox(height: 20),
            if (coursesAsync.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.amber),
                ),
              )
            else if (coursesAsync.hasError)
              Card(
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
                  child: Text(
                    'Create at least one course on your Creator Dashboard before running Generative AI Studio.',
                    style: textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else ...[
              Text('1. Target Course & Optional Lesson',
                  style: textTheme.titleSmall),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedCourseId,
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
                  decoration: const InputDecoration(
                    labelText: 'Lesson (optional — required to auto-apply summary/quiz)',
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
                      : (value) => setState(() => _selectedLessonId = value),
                ),
              ],
              if (selectedLesson?.transcript?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(
                      Icons.description_outlined,
                      size: 16,
                      color: AppColors.aiViolet,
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
              const SizedBox(height: 20),
              Text('2. Choose Generation Mode', style: textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mode in GenAiStudioMode.values)
                    ChoiceChip(
                      label: Text(mode.label),
                      selected: _selectedMode == mode,
                      selectedColor: AppColors.aiViolet.withValues(alpha: 0.25),
                      onSelected: _isGenerating
                          ? null
                          : (_) => setState(() => _selectedMode = mode),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('3. Topic Brief or Lesson Transcript',
                  style: textTheme.titleSmall),
              const SizedBox(height: 10),
              TextFormField(
                controller: _inputController,
                enabled: !_isGenerating,
                maxLines: 6,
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
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generate,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Color(0xFF1A1205),
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  _isGenerating
                      ? 'Generating ${_selectedMode.label}...'
                      : 'Generate ${_selectedMode.label}',
                ),
              ),
            ],
            if (_lastResult != null) ...[
              const SizedBox(height: 24),
              _GeneratedDraftCard(
                result: _lastResult!,
                onOpenInbox: () =>
                    context.push('${AppRoutes.creatorDashboard}/inbox'),
              ),
            ],
          ],
        ),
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
    final prettyJson = const JsonEncoder.withIndent('  ').convert(result.draft);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: AppColors.aiViolet.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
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
                      const SnackBar(content: Text('Draft copied to clipboard.')),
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
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
              ),
              child: SelectableText(
                _formatDraftReadable(result),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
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
