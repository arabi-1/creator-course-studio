import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../dashboard/presentation/widgets/plan_upgrade_sheet.dart';
import '../domain/tutor_message.dart';
import 'student_extras_providers.dart';

/// Student grounded AI Tutor Chat screen (`/student/course/:courseId/tutor`)
/// matching Stitch `student_ai_tutor_chat/code.html`.
class AiTutorScreen extends ConsumerStatefulWidget {
  const AiTutorScreen({
    super.key,
    required this.courseId,
  });

  final String courseId;

  @override
  ConsumerState<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends ConsumerState<AiTutorScreen> {
  final _questionController = TextEditingController();
  final _scrollController = ScrollController();

  bool _isSending = false;
  String? _quotaWarning;
  String? _inputError;

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.studentDashboard);
    }
  }

  Future<void> _sendQuestion() async {
    if (_isSending) return;

    final validationError =
        InputValidators.validateTutorQuestion(_questionController.text);
    if (validationError != null) {
      setState(() => _inputError = validationError);
      return;
    }

    final cleanQuestion = InputValidators.sanitizeText(
      _questionController.text,
      collapseNewlines: false,
    );

    setState(() {
      _isSending = true;
      _quotaWarning = null;
      _inputError = null;
    });

    try {
      final result = await ref
          .read(tutorMessagesProvider(widget.courseId).notifier)
          .askQuestion(cleanQuestion);

      _questionController.clear();
      _scrollToBottom();

      if (!mounted) return;
      if (result.shouldEscalate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Question escalated to your creator for a direct reply.',
            ),
          ),
        );
      }
    } on QuotaExceededException catch (error) {
      if (!mounted) return;
      setState(() => _quotaWarning = error.message);
      showQuotaExceededSnackBar(context, error.message);
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Could not reach AI Tutor. Please try again.');
    } finally {
      if (mounted) setState(() => _isSending = false);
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

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isRouteIdValid = InputValidators.isValidRouteId(widget.courseId);
    if (!isRouteIdValid) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('AI Course Tutor'),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: ThemeToggleButton(),
            ),
          ],
        ),
        body: ResourceNotFoundView(
          title: 'Course not found',
          message:
              'This course tutor link is invalid or the course does not exist.',
          onGoBack: _navigateBack,
        ),
      );
    }

    final messagesAsync = ref.watch(tutorMessagesProvider(widget.courseId));
    final courseTitle = ref
        .watch(courseDetailProvider(widget.courseId))
        .valueOrNull
        ?.course
        .title;
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final plan = profile?.plan ?? SubscriptionPlan.free;
    final used = profile?.tutorQuestionsUsed ?? 0;
    final limit = plan.maxTutorQuestionsPerMonth;
    final remaining = (limit - used).clamp(0, limit);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    'AI Course Tutor',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(width: 8),
                const StudioPillBadge(
                  label: 'Grounded',
                  variant: StudioBadgeVariant.ai,
                ),
              ],
            ),
            Text(
              '${courseTitle ?? 'Course'} • $remaining/$limit left',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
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
        child: Column(
          children: [
            if (_quotaWarning != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.coralSurface,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: colors.outline),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colors.onCoralSurface,
                      size: 20,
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
            Expanded(
              child: messagesAsync.when(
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
                          size: 40,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          error is AppException
                              ? error.message
                              : 'Failed to load tutor conversation.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => ref
                              .read(
                                tutorMessagesProvider(widget.courseId).notifier,
                              )
                              .refresh(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (messages) {
                  if (messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: colors.aiSurface,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.lg),
                              ),
                              child: Icon(
                                Icons.smart_toy_rounded,
                                color: colors.onAiSurface,
                                size: 30,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Ask anything about this course',
                              style: textTheme.headlineMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Answers are grounded strictly in the creator\'s lesson transcripts with citations. Off-syllabus questions escalate straight to your creator.',
                              style: textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      return _TutorTurnWidget(message: messages[index]);
                    },
                  );
                },
              ),
            ),

            // Stitch Bottom Chat Input Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: colors.surfaceCard,
                border: Border(top: BorderSide(color: colors.outline)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      enabled: !_isSending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      inputFormatters: InputValidators.standardTextFormatters(
                        maxLength: 500,
                        singleLine: false,
                      ),
                      onChanged: (_) {
                        if (_inputError != null) {
                          setState(() => _inputError = null);
                        }
                      },
                      onSubmitted: (_) => _sendQuestion(),
                      decoration: InputDecoration(
                        hintText: 'Ask about this course...',
                        errorText: _inputError,
                        errorMaxLines: 2,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isSending ? null : _sendQuestion,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: _isSending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.onPrimary,
                                  ),
                                )
                              : const Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 20,
                                  color: AppColors.onPrimary,
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorTurnWidget extends StatelessWidget {
  const _TutorTurnWidget({required this.message});

  final TutorMessage message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Stitch Coral Student Bubble
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 310),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Text(
              message.question,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.onPrimary),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Stitch Grounded AI Tutor Card
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (message.escalated)
                          const StudioPillBadge(
                            label: 'Escalated to Creator',
                            variant: StudioBadgeVariant.ai,
                            icon: Icons.support_agent_rounded,
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.smart_toy_rounded,
                                size: 15,
                                color: colors.onAiSurface,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'AI Course Tutor',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.onAiSurface,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SelectableText(
                      message.answer,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    if (message.citedLessonTitle?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Divider(color: colors.outline),
                      const SizedBox(height: 8),
                      StudioPillBadge(
                        label: message.citedLessonTitle!,
                        variant: StudioBadgeVariant.ai,
                        icon: Icons.play_circle_outline_rounded,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
