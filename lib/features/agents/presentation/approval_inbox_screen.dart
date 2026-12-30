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
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../courses/presentation/widgets/course_form_sheet.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../domain/approval_item.dart';
import 'approval_inbox_providers.dart';

/// Creator Human-in-the-Loop Approval Inbox (`/creator/inbox`) matching Stitch.
class ApprovalInboxScreen extends ConsumerStatefulWidget {
  const ApprovalInboxScreen({super.key});

  @override
  ConsumerState<ApprovalInboxScreen> createState() =>
      _ApprovalInboxScreenState();
}

class _ApprovalInboxScreenState extends ConsumerState<ApprovalInboxScreen> {
  ApprovalStatus _selectedFilter = ApprovalStatus.pending;
  final Set<String> _rejectingIds = <String>{};

  Future<void> _openReviewSheet(ApprovalItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ApprovalReviewSheet(item: item),
    );
  }

  Future<void> _quickReject(ApprovalItem item) async {
    if (_rejectingIds.contains(item.id)) return;
    setState(() => _rejectingIds.add(item.id));
    try {
      await ref.read(approvalInboxProvider.notifier).rejectItem(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft moved to Rejected.')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      final colors = context.studioColors;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message,
            style: TextStyle(color: colors.onErrorSurface),
          ),
          backgroundColor: colors.errorSurface,
        ),
      );
    } finally {
      if (mounted) setState(() => _rejectingIds.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final inboxAsync = ref.watch(approvalInboxProvider);
    final courses = ref.watch(creatorCoursesProvider).valueOrNull ?? const [];
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    final allItems = inboxAsync.valueOrNull ?? const <ApprovalItem>[];
    final pendingCount =
        allItems.where((i) => i.status == ApprovalStatus.pending).length;
    final filtered =
        allItems.where((i) => i.status == _selectedFilter).toList();

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'Approval Inbox',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              alignment: Alignment.center,
              child: Text(
                '$pendingCount',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.onPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.outline),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh inbox',
            onPressed: () =>
                ref.read(approvalInboxProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: StudioSegmentedTabs<ApprovalStatus>(
                selected: _selectedFilter,
                options: [
                  (ApprovalStatus.pending, 'Pending ($pendingCount)'),
                  (ApprovalStatus.approved, 'Approved'),
                  (ApprovalStatus.rejected, 'Rejected'),
                ],
                onChanged: (status) =>
                    setState(() => _selectedFilter = status),
              ),
            ),
            Expanded(
              child: inboxAsync.when(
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
                              : 'Could not load approval inbox.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () => ref
                              .read(approvalInboxProvider.notifier)
                              .refresh(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (_) {
                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: colors.onSurfaceMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No ${_selectedFilter.label.toLowerCase()} drafts',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'AI agents never publish lessons or send student notifications without your approval here.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () =>
                        ref.read(approvalInboxProvider.notifier).refresh(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _InboxCard(
                          item: item,
                          onTap: () => _openReviewSheet(item),
                          onReject: item.isPending
                              ? () => _quickReject(item)
                              : null,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FloatingCoralNavBar(
        currentIndex: 3,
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
            onTap: () =>
                context.push('${AppRoutes.creatorDashboard}/ai-studio'),
          ),
          FloatingNavItem(
            label: 'Inbox',
            icon: Icons.inbox_outlined,
            activeIcon: Icons.inbox_rounded,
            badgeCount: pendingCount,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard({
    required this.item,
    required this.onTap,
    this.onReject,
  });

  final ApprovalItem item;
  final VoidCallback onTap;
  final VoidCallback? onReject;

  IconData _badgeIcon(ApprovalAgentType type) {
    return switch (type) {
      ApprovalAgentType.courseBuilder => Icons.auto_awesome_rounded,
      ApprovalAgentType.genaiStudio => Icons.auto_fix_high_rounded,
      ApprovalAgentType.tutorEscalation => Icons.smart_toy_outlined,
      ApprovalAgentType.engagement => Icons.campaign_rounded,
    };
  }

  String _previewDescription(ApprovalItem item) {
    final p = item.payload;
    if (p['summary'] is String && (p['summary'] as String).trim().isNotEmpty) {
      return (p['summary'] as String).trim();
    }
    if (p['question'] is String && (p['question'] as String).trim().isNotEmpty) {
      return 'Student question: "${(p['question'] as String).trim()}"';
    }
    if (p['reminder_body'] is String &&
        (p['reminder_body'] as String).trim().isNotEmpty) {
      return (p['reminder_body'] as String).trim();
    }
    return item.isPending
        ? 'Tap to review, edit, and approve or reject this AI draft.'
        : 'Tap to inspect the archived draft payload.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StudioPillBadge(
                    label: item.agentType.value,
                    variant: StudioBadgeVariant.ai,
                    icon: _badgeIcon(item.agentType),
                  ),
                  const Spacer(),
                  if (!item.isPending)
                    StudioPillBadge(
                      label: item.status.label,
                      variant: item.status == ApprovalStatus.approved
                          ? StudioBadgeVariant.success
                          : StudioBadgeVariant.error,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                _previewDescription(item),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium,
              ),
              if (item.isPending) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _PillActionButton(
                        label: 'Review',
                        background: AppColors.primary,
                        foreground: AppColors.onPrimary,
                        onTap: onTap,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PillActionButton(
                        label: 'Edit',
                        background: colors.surfaceElevated,
                        foreground: colors.onSurface,
                        borderColor: colors.outline,
                        onTap: onTap,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PillActionButton(
                        label: 'Reject',
                        background: colors.errorSurface,
                        foreground: colors.onErrorSurface,
                        onTap: onReject ?? onTap,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PillActionButton extends StatelessWidget {
  const _PillActionButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: StadiumBorder(
        side: borderColor != null
            ? BorderSide(color: borderColor!)
            : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                ),
          ),
        ),
      ),
    );
  }
}

class _ApprovalReviewSheet extends ConsumerStatefulWidget {
  const _ApprovalReviewSheet({required this.item});

  final ApprovalItem item;

  @override
  ConsumerState<_ApprovalReviewSheet> createState() =>
      _ApprovalReviewSheetState();
}

class _ApprovalReviewSheetState extends ConsumerState<_ApprovalReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _primaryTextController;
  late final TextEditingController _secondaryTextController;
  bool _isBusy = false;

  ApprovalItem get item => widget.item;

  @override
  void initState() {
    super.initState();
    final payload = item.payload;

    switch (item.agentType) {
      case ApprovalAgentType.courseBuilder:
        _primaryTextController = TextEditingController(
          text: (payload['summary'] as String?) ?? '',
        );
        _secondaryTextController = TextEditingController(
          text: const JsonEncoder.withIndent('  ')
              .convert(payload['questions'] ?? const []),
        );
      case ApprovalAgentType.genaiStudio:
        final draft = payload['draft'];
        final mode = (payload['mode'] as String?) ?? '';
        if (mode == 'summary' && draft is Map) {
          _primaryTextController = TextEditingController(
            text: (draft['summary'] as String?) ?? '',
          );
        } else {
          _primaryTextController = TextEditingController(
            text: const JsonEncoder.withIndent('  ').convert(draft ?? payload),
          );
        }
        _secondaryTextController = TextEditingController();
      case ApprovalAgentType.engagement:
        _primaryTextController = TextEditingController(
          text: (payload['reminder_title'] as String?) ??
              'Keep going with your course!',
        );
        _secondaryTextController = TextEditingController(
          text: (payload['reminder_body'] as String?) ?? '',
        );
      case ApprovalAgentType.tutorEscalation:
        _primaryTextController = TextEditingController(
          text: (payload['creator_reply'] as String?) ?? '',
        );
        _secondaryTextController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _primaryTextController.dispose();
    _secondaryTextController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildEditedPayload() {
    final copy = Map<String, dynamic>.from(item.payload);
    switch (item.agentType) {
      case ApprovalAgentType.courseBuilder:
        copy['summary'] = InputValidators.sanitizeText(
          _primaryTextController.text,
          collapseNewlines: false,
        );
        final rawQuestions = InputValidators.sanitizeText(
          _secondaryTextController.text,
          collapseNewlines: false,
        );
        if (rawQuestions.isNotEmpty) {
          final quizErr =
              InputValidators.validateApprovalQuizJson(rawQuestions);
          if (quizErr != null) {
            throw AppException(quizErr);
          }
          final parsed = jsonDecode(rawQuestions);
          if (parsed is List) {
            copy['questions'] = parsed;
          }
        }
      case ApprovalAgentType.genaiStudio:
        final mode = (copy['mode'] as String?) ?? '';
        if (mode == 'summary' && copy['draft'] is Map) {
          final draftCopy = Map<String, dynamic>.from(copy['draft'] as Map);
          draftCopy['summary'] = InputValidators.sanitizeText(
            _primaryTextController.text,
            collapseNewlines: false,
          );
          copy['draft'] = draftCopy;
        }
      case ApprovalAgentType.engagement:
        copy['reminder_title'] =
            InputValidators.sanitizeText(_primaryTextController.text);
        copy['reminder_body'] = InputValidators.sanitizeText(
          _secondaryTextController.text,
          collapseNewlines: false,
        );
      case ApprovalAgentType.tutorEscalation:
        final reply = InputValidators.sanitizeText(
          _primaryTextController.text,
          collapseNewlines: false,
        );
        copy['creator_reply'] = reply;
    }
    return copy;
  }

  Future<void> _approve() async {
    if (_isBusy) return;
    if (!(_formKey.currentState?.validate() ?? true)) return;

    setState(() => _isBusy = true);
    try {
      final editedPayload = _buildEditedPayload();
      await ref.read(approvalInboxProvider.notifier).approveItem(
            item: item,
            editedPayload: editedPayload,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Approved "${item.title}"!')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Failed to approve item. Please try again.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _reject() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(approvalInboxProvider.notifier).rejectItem(item);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft rejected.')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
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
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final editable = item.isPending && !_isBusy;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  StudioPillBadge(
                    label: item.agentType.label,
                    variant: StudioBadgeVariant.ai,
                  ),
                  StudioPillBadge(
                    label: item.status.label,
                    variant: item.isPending
                        ? StudioBadgeVariant.coral
                        : (item.status == ApprovalStatus.approved
                            ? StudioBadgeVariant.success
                            : StudioBadgeVariant.error),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ..._buildAgentFields(context, editable),
              const SizedBox(height: 18),
              if (item.isPending)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: colors.errorSurface,
                          foregroundColor: colors.onErrorSurface,
                          side: BorderSide.none,
                        ),
                        onPressed: _isBusy ? null : _reject,
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isBusy ? null : _approve,
                        child: _isBusy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : Text(_approveButtonLabel()),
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

  String _approveButtonLabel() {
    return switch (item.agentType) {
      ApprovalAgentType.courseBuilder => 'Approve & Publish',
      ApprovalAgentType.genaiStudio => 'Approve Draft',
      ApprovalAgentType.engagement => 'Approve & Notify Students',
      ApprovalAgentType.tutorEscalation => 'Send Reply & Approve',
    };
  }

  List<Widget> _buildAgentFields(BuildContext context, bool editable) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final payload = item.payload;

    switch (item.agentType) {
      case ApprovalAgentType.courseBuilder:
        return [
          TextFormField(
            controller: _primaryTextController,
            enabled: editable,
            maxLines: 4,
            inputFormatters: InputValidators.standardTextFormatters(
              maxLength: 2000,
              singleLine: false,
            ),
            validator: (value) => InputValidators.validateDescription(
              value,
              fieldLabel: 'lesson summary',
              minLength: 5,
              maxLength: 2000,
            ),
            decoration: const InputDecoration(
              labelText: 'Lesson Summary (published to lesson on approval)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _secondaryTextController,
            enabled: editable,
            maxLines: 7,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            inputFormatters: InputValidators.standardTextFormatters(
              maxLength: 10000,
              singleLine: false,
            ),
            validator: InputValidators.validateApprovalQuizJson,
            decoration: const InputDecoration(
              labelText: 'Quiz MCQs JSON (published to quizzes on approval)',
              alignLabelWithHint: true,
            ),
          ),
        ];

      case ApprovalAgentType.genaiStudio:
        final mode = (payload['mode'] as String?) ?? 'draft';
        return [
          TextFormField(
            controller: _primaryTextController,
            enabled: editable && mode == 'summary',
            maxLines: 8,
            inputFormatters: InputValidators.standardTextFormatters(
              maxLength: 5000,
              singleLine: false,
            ),
            validator: mode == 'summary'
                ? (value) => InputValidators.validateDescription(
                      value,
                      fieldLabel: 'summary draft',
                      minLength: 5,
                      maxLength: 2000,
                    )
                : null,
            decoration: InputDecoration(
              labelText: 'AI Studio Output ($mode)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: _primaryTextController.text),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy Text'),
            ),
          ),
        ];

      case ApprovalAgentType.engagement:
        final report = (payload['weekly_summary_report'] as String?) ?? '';
        final targetCount =
            (payload['target_student_ids'] as List<dynamic>?)?.length ?? 0;
        return [
          if (report.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: colors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Weekly Summary Report', style: textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Text(report, style: textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            'Will notify $targetCount flagged student(s) upon approval:',
            style: textTheme.bodySmall?.copyWith(color: colors.onAiSurface),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _primaryTextController,
            enabled: editable,
            inputFormatters: InputValidators.standardTextFormatters(
              maxLength: 100,
            ),
            validator: (value) => InputValidators.validateTitle(
              value,
              fieldLabel: 'reminder title',
              minLength: 3,
              maxLength: 100,
            ),
            decoration: const InputDecoration(labelText: 'Reminder Title'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _secondaryTextController,
            enabled: editable,
            maxLines: 4,
            inputFormatters: InputValidators.standardTextFormatters(
              maxLength: 2000,
              singleLine: false,
            ),
            validator: (value) => InputValidators.validateDescription(
              value,
              fieldLabel: 'reminder message',
              minLength: 5,
              maxLength: 2000,
            ),
            decoration: const InputDecoration(
              labelText: 'Reminder Message',
              alignLabelWithHint: true,
            ),
          ),
        ];

      case ApprovalAgentType.tutorEscalation:
        final studentName = (payload['student_name'] as String?) ?? 'Student';
        final question = (payload['question'] as String?) ?? '';
        return [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: colors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question from $studentName',
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.onCoralSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(question, style: textTheme.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _primaryTextController,
            enabled: editable,
            maxLines: 4,
            inputFormatters: InputValidators.standardTextFormatters(
              maxLength: 2000,
              singleLine: false,
            ),
            validator: (value) => InputValidators.validateDescription(
              value,
              fieldLabel: 'student reply',
              minLength: 5,
              maxLength: 2000,
            ),
            decoration: const InputDecoration(
              labelText:
                  'Your Reply (sent to student notifications on approval)',
              hintText: 'Write a clear explanation for your student...',
              alignLabelWithHint: true,
            ),
          ),
        ];
    }
  }
}
