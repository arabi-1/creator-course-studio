import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../domain/quiz_models.dart';
import 'student_extras_providers.dart';

/// Student Lesson Quiz Taker screen (`/student/lesson/:lessonId/quiz`).
class QuizTakerScreen extends ConsumerStatefulWidget {
  const QuizTakerScreen({
    super.key,
    required this.lessonId,
  });

  final String lessonId;

  @override
  ConsumerState<QuizTakerScreen> createState() => _QuizTakerScreenState();
}

class _QuizTakerScreenState extends ConsumerState<QuizTakerScreen> {
  final Map<int, int> _selectedOptions = <int, int>{};
  QuizScoreResult? _result;
  bool _isSubmitting = false;

  Future<void> _submitQuiz(LessonQuiz quiz) async {
    if (_isSubmitting) return;
    if (_selectedOptions.length < quiz.questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all questions before submitting.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final evaluated = QuizScorer.evaluate(
        questions: quiz.questions,
        selectedOptionByQuestionIndex: _selectedOptions,
      );

      await ref.read(quizAttemptsProvider(quiz.id).notifier).submitAttempt(
            score: evaluated.score,
            total: evaluated.total,
          );

      if (!mounted) return;
      setState(() => _result = evaluated);
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Failed to submit quiz attempt.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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

  void _retry() {
    setState(() {
      _selectedOptions.clear();
      _result = null;
    });
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.studentDashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRouteIdValid = InputValidators.isValidRouteId(widget.lessonId);
    if (!isRouteIdValid) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Lesson Quiz'),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: ThemeToggleButton(),
            ),
          ],
        ),
        body: ResourceNotFoundView(
          title: 'Lesson not found',
          message:
              'This lesson quiz link is invalid or the lesson does not exist.',
          onGoBack: _navigateBack,
        ),
      );
    }

    final quizAsync = ref.watch(lessonQuizProvider(widget.lessonId));
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lesson Quiz'),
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
        child: quizAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: colors.onErrorSurface,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    error is AppException
                        ? error.message
                        : 'Could not load lesson quiz.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () =>
                        ref.invalidate(lessonQuizProvider(widget.lessonId)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (quiz) {
            if (quiz == null || quiz.questions.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.quiz_outlined,
                        size: 50,
                        color: colors.onSurfaceMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No published quiz yet',
                        style: textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your creator has not published a quiz for this lesson yet. Check back soon!',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              );
            }

            final attempts =
                ref.watch(quizAttemptsProvider(quiz.id)).valueOrNull ??
                    const <QuizAttempt>[];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_result != null) ...[
                  _ScoreBanner(result: _result!, onRetry: _retry),
                  const SizedBox(height: 16),
                ] else if (attempts.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 18,
                            color: colors.onCoralSurface,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Last attempt: ${attempts.first.score}/${attempts.first.total} (${attempts.first.percentage}%)',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                for (var qIndex = 0; qIndex < quiz.questions.length; qIndex++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _QuestionCard(
                      index: qIndex,
                      total: quiz.questions.length,
                      question: quiz.questions[qIndex],
                      selectedOption: _selectedOptions[qIndex],
                      submitted: _result != null,
                      onSelect: (_result != null || _isSubmitting)
                          ? null
                          : (optIndex) {
                              setState(
                                () => _selectedOptions[qIndex] = optIndex,
                              );
                            },
                    ),
                  ),
                if (_result == null)
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : () => _submitQuiz(quiz),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 19,
                          ),
                    label: Text(
                      _isSubmitting ? 'Submitting...' : 'Submit Quiz',
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ScoreBanner extends StatelessWidget {
  const _ScoreBanner({
    required this.result,
    required this.onRetry,
  });

  final QuizScoreResult result;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final bg = result.passed ? colors.successSurface : colors.coralSurface;
    final fg = result.passed ? colors.onSuccessSurface : colors.onCoralSurface;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        children: [
          Icon(
            result.passed
                ? Icons.emoji_events_rounded
                : Icons.replay_circle_filled_rounded,
            color: fg,
            size: 40,
          ),
          const SizedBox(height: 10),
          Text(
            '${result.score} / ${result.total} (${result.percentage}%)',
            style: textTheme.headlineLarge?.copyWith(
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            result.passed
                ? 'Great job! Review the explanations below.'
                : 'Keep practicing! Review the answers below and retry.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: fg),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry Quiz'),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.total,
    required this.question,
    required this.selectedOption,
    required this.submitted,
    required this.onSelect,
  });

  final int index;
  final int total;
  final dynamic question;
  final int? selectedOption;
  final bool submitted;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final options = question.options as List<String>;
    final correctIndex = question.correctIndex as int;
    final explanation = question.explanation as String;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${index + 1}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onCoralSurface,
                  ),
                ),
                StudioPillBadge(
                  label: '${index + 1} / $total',
                  variant: StudioBadgeVariant.ai,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(question.question as String, style: textTheme.titleMedium),
            const SizedBox(height: 14),
            for (var i = 0; i < options.length; i++) ...[
              _OptionTile(
                label: options[i],
                isSelected: selectedOption == i,
                isCorrect: submitted && i == correctIndex,
                isWrongSelection:
                    submitted && selectedOption == i && i != correctIndex,
                onTap: onSelect == null ? null : () => onSelect!(i),
              ),
              const SizedBox(height: 8),
            ],
            if (submitted && explanation.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Text(
                  'Explanation: $explanation',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.isSelected,
    required this.isCorrect,
    required this.isWrongSelection,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isCorrect;
  final bool isWrongSelection;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;

    Color borderColor = colors.outline;
    Color fillColor = colors.surfaceElevated;
    Color textColor = colors.onSurface;
    IconData icon = Icons.radio_button_unchecked_rounded;
    Color iconColor = colors.onSurfaceMuted;

    if (isCorrect) {
      borderColor = AppColors.success;
      fillColor = colors.successSurface;
      textColor = colors.onSuccessSurface;
      icon = Icons.check_circle_rounded;
      iconColor = colors.onSuccessSurface;
    } else if (isWrongSelection) {
      borderColor = AppColors.error;
      fillColor = colors.errorSurface;
      textColor = colors.onErrorSurface;
      icon = Icons.cancel_rounded;
      iconColor = colors.onErrorSurface;
    } else if (isSelected) {
      borderColor = AppColors.primary;
      fillColor = colors.coralSurface;
      textColor = colors.onCoralSurface;
      icon = Icons.radio_button_checked_rounded;
      iconColor = AppColors.primary;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.md),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: textColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
