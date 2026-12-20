import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../domain/approval_item.dart';
import 'approval_inbox_providers.dart';

/// Creator Human-in-the-Loop Approval Inbox (`/creator/inbox`).
class ApprovalInboxScreen extends ConsumerStatefulWidget {
  const ApprovalInboxScreen({super.key});

  @override
  ConsumerState<ApprovalInboxScreen> createState() =>
      _ApprovalInboxScreenState();
}

class _ApprovalInboxScreenState extends ConsumerState<ApprovalInboxScreen> {
  ApprovalStatus _selectedFilter = ApprovalStatus.pending;

  Future<void> _openReviewSheet(ApprovalItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (context) => _ApprovalReviewSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inboxAsync = ref.watch(approvalInboxProvider);
    final textTheme = Theme.of(context).textTheme;

    final allItems = inboxAsync.valueOrNull ?? const <ApprovalItem>[];
    final pendingCount =
        allItems.where((i) => i.status == ApprovalStatus.pending).length;
    final filtered =
        allItems.where((i) => i.status == _selectedFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Approval Inbox'),
        actions: [
          IconButton(
            tooltip: 'Refresh inbox',
            onPressed: () =>
                ref.read(approvalInboxProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SegmentedButton<ApprovalStatus>(
                segments: [
                  ButtonSegment(
                    value: ApprovalStatus.pending,
                    label: Text('Pending ($pendingCount)'),
                  ),
                  const ButtonSegment(
                    value: ApprovalStatus.approved,
                    label: Text('Approved'),
                  ),
                  const ButtonSegment(
                    value: ApprovalStatus.rejected,
                    label: Text('Rejected'),
                  ),
                ],
                selected: {_selectedFilter},
                onSelectionChanged: (selection) {
                  setState(() => _selectedFilter = selection.first);
                },
              ),
            ),
            Expanded(
              child: inboxAsync.when(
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
                            const Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: AppColors.textMuted,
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
                    color: AppColors.amber,
                    onRefresh: () =>
                        ref.read(approvalInboxProvider.notifier).refresh(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _InboxCard(
                          item: item,
                          onTap: () => _openReviewSheet(item),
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
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard({
    required this.item,
    required this.onTap,
  });

  final ApprovalItem item;
  final VoidCallback onTap;

  Color _badgeColor(ApprovalAgentType type) {
    return switch (type) {
      ApprovalAgentType.courseBuilder => AppColors.amber,
      ApprovalAgentType.genaiStudio => AppColors.aiViolet,
      ApprovalAgentType.tutorEscalation => AppColors.coral,
      ApprovalAgentType.engagement => AppColors.info,
    };
  }

  IconData _badgeIcon(ApprovalAgentType type) {
    return switch (type) {
      ApprovalAgentType.courseBuilder => Icons.auto_awesome_mosaic_rounded,
      ApprovalAgentType.genaiStudio => Icons.auto_fix_high_rounded,
      ApprovalAgentType.tutorEscalation => Icons.support_agent_rounded,
      ApprovalAgentType.engagement => Icons.campaign_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = _badgeColor(item.agentType);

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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_badgeIcon(item.agentType),
                            size: 14, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          item.agentType.label,
                          style: textTheme.bodySmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    item.status.label.toUpperCase(),
                    style: textTheme.bodySmall?.copyWith(
                      color: switch (item.status) {
                        ApprovalStatus.pending => AppColors.warning,
                        ApprovalStatus.approved => AppColors.success,
                        ApprovalStatus.rejected => AppColors.error,
                      },
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(item.title, style: textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                item.isPending
                    ? 'Tap to review, edit, and approve or reject.'
                    : 'Tap to view archived draft details.',
                style: textTheme.bodySmall,
              ),
            ],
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
        copy['summary'] = _primaryTextController.text.trim();
        final rawQuestions = _secondaryTextController.text.trim();
        if (rawQuestions.isNotEmpty) {
          try {
            final parsed = jsonDecode(rawQuestions);
            if (parsed is List) {
              copy['questions'] = parsed;
            }
          } catch (_) {
            throw const AppException(
              'Quiz JSON is invalid. Please fix JSON syntax before approving.',
            );
          }
        }
      case ApprovalAgentType.genaiStudio:
        final mode = (copy['mode'] as String?) ?? '';
        if (mode == 'summary' && copy['draft'] is Map) {
          final draftCopy =
              Map<String, dynamic>.from(copy['draft'] as Map);
          draftCopy['summary'] = _primaryTextController.text.trim();
          copy['draft'] = draftCopy;
        }
      case ApprovalAgentType.engagement:
        copy['reminder_title'] = _primaryTextController.text.trim();
        copy['reminder_body'] = _secondaryTextController.text.trim();
      case ApprovalAgentType.tutorEscalation:
        copy['creator_reply'] = _primaryTextController.text.trim();
    }
    return copy;
  }

  Future<void> _approve() async {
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
          content: const Text('Failed to approve item. Please try again.'),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _reject() async {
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final editable = item.isPending && !_isBusy;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(item.title, style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${item.agentType.label} • Status: ${item.status.label}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.amber),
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
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      onPressed: _isBusy ? null : _reject,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isBusy ? null : _approve,
                      child: _isBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Color(0xFF1A1205),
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
    final payload = item.payload;

    switch (item.agentType) {
      case ApprovalAgentType.courseBuilder:
        return [
          TextFormField(
            controller: _primaryTextController,
            enabled: editable,
            maxLines: 4,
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
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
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
            style: textTheme.bodySmall?.copyWith(color: AppColors.info),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _primaryTextController,
            enabled: editable,
            decoration: const InputDecoration(
              labelText: 'Reminder Title',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _secondaryTextController,
            enabled: editable,
            maxLines: 4,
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
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question from $studentName',
                  style: textTheme.titleSmall?.copyWith(color: AppColors.coral),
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
            decoration: const InputDecoration(
              labelText: 'Your Reply (sent to student notifications on approval)',
              hintText: 'Write a clear explanation for your student...',
              alignLabelWithHint: true,
            ),
          ),
        ];
    }
  }
}
