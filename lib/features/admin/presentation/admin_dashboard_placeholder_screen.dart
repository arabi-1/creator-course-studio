import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/moderation_report.dart';
import 'admin_providers.dart';

enum _AdminTab { users, courses, reports }

/// 3-tab Admin Moderation Panel styled with the Stitch Hero Header & Segmented Pills.
class AdminDashboardPlaceholderScreen extends ConsumerStatefulWidget {
  const AdminDashboardPlaceholderScreen({super.key});

  @override
  ConsumerState<AdminDashboardPlaceholderScreen> createState() =>
      _AdminDashboardPlaceholderScreenState();
}

class _AdminDashboardPlaceholderScreenState
    extends ConsumerState<AdminDashboardPlaceholderScreen> {
  _AdminTab _activeTab = _AdminTab.users;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    final openReportsCount = (ref.watch(adminReportsProvider).valueOrNull ??
            const <ModerationReport>[])
        .where((r) => r.isOpen)
        .length;

    return Scaffold(
      body: Column(
        children: [
          StudioHeroHeader(
            title: 'Admin Moderation',
            subtitle: 'Signed in as ${profile?.displayName ?? 'Admin'}',
            actions: [
              const ThemeToggleButton(onHeroSurface: true),
              StudioCircleIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Refresh all tabs',
                onHeroSurface: true,
                onTap: () {
                  ref.read(adminUsersProvider.notifier).refresh();
                  ref.read(adminCoursesProvider.notifier).refresh();
                  ref.read(adminReportsProvider.notifier).refresh();
                },
              ),
              StudioCircleIconButton(
                icon: Icons.logout_rounded,
                tooltip: 'Sign out',
                onHeroSurface: true,
                onTap: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: StudioSegmentedTabs<_AdminTab>(
              selected: _activeTab,
              options: [
                (_AdminTab.users, 'Users'),
                (_AdminTab.courses, 'Courses'),
                (
                  _AdminTab.reports,
                  openReportsCount > 0
                      ? 'Reports ($openReportsCount)'
                      : 'Reports',
                ),
              ],
              onChanged: (tab) => setState(() => _activeTab = tab),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: switch (_activeTab) {
                _AdminTab.users => const _AdminUsersTab(),
                _AdminTab.courses => const _AdminCoursesTab(),
                _AdminTab.reports => const _AdminReportsTab(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminUsersTab extends ConsumerStatefulWidget {
  const _AdminUsersTab();

  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  String _searchQuery = '';
  UserRole? _roleFilter;
  final Set<String> _busyUserIds = <String>{};

  Future<void> _toggleSuspend(UserProfile user) async {
    if (_busyUserIds.contains(user.id)) return;
    setState(() => _busyUserIds.add(user.id));
    try {
      final updated =
          await ref.read(adminUsersProvider.notifier).toggleSuspended(user);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.isSuspended
                ? 'Suspended ${updated.displayName}.'
                : 'Re-activated ${updated.displayName}.',
          ),
        ),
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
      if (mounted) setState(() => _busyUserIds.remove(user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final currentAdminId = ref.watch(authControllerProvider).valueOrNull?.id;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                inputFormatters: InputValidators.standardTextFormatters(
                  maxLength: 120,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: const InputDecoration(
                  hintText: 'Search users by name or email...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _roleFilter == null,
                      onSelected: (_) => setState(() => _roleFilter = null),
                    ),
                    const SizedBox(width: 8),
                    for (final role in UserRole.values) ...[
                      ChoiceChip(
                        label: Text(role.label),
                        selected: _roleFilter == role,
                        onSelected: (_) => setState(() => _roleFilter = role),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: usersAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (error, _) => _AdminErrorView(
              message: error is AppException
                  ? error.message
                  : 'Failed to load users.',
              onRetry: () => ref.read(adminUsersProvider.notifier).refresh(),
            ),
            data: (users) {
              final filtered = users.where((user) {
                if (_roleFilter != null && user.role != _roleFilter) {
                  return false;
                }
                return InputValidators.matchesSafeSearchQuery(
                  haystack: '${user.fullName} ${user.email}',
                  rawQuery: _searchQuery,
                );
              }).toList(growable: false);

              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    'No results found.',
                    style: textTheme.bodyMedium,
                  ),
                );
              }

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () =>
                    ref.read(adminUsersProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    final isSelf = user.id == currentAdminId;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.titleSmall,
                                      ),
                                      Text(
                                        user.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: !user.isSuspended,
                                  activeThumbColor: AppColors.success,
                                  onChanged:
                                      (isSelf || _busyUserIds.contains(user.id))
                                          ? null
                                          : (_) => _toggleSuspend(user),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StudioPillBadge(
                                  label: user.role.label.toUpperCase(),
                                  variant: switch (user.role) {
                                    UserRole.creator =>
                                      StudioBadgeVariant.coral,
                                    UserRole.student =>
                                      StudioBadgeVariant.neutral,
                                    UserRole.admin => StudioBadgeVariant.ai,
                                  },
                                ),
                                StudioPillBadge(
                                  label: '${user.plan.label.toUpperCase()} PLAN',
                                  variant: StudioBadgeVariant.neutral,
                                ),
                                StudioPillBadge(
                                  label: user.isSuspended
                                      ? 'SUSPENDED'
                                      : 'ACTIVE',
                                  variant: user.isSuspended
                                      ? StudioBadgeVariant.error
                                      : StudioBadgeVariant.success,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AdminCoursesTab extends ConsumerStatefulWidget {
  const _AdminCoursesTab();

  @override
  ConsumerState<_AdminCoursesTab> createState() => _AdminCoursesTabState();
}

class _AdminCoursesTabState extends ConsumerState<_AdminCoursesTab> {
  bool _flaggedOnly = false;
  final Set<String> _busyCourseIds = <String>{};

  Future<void> _toggleFlagged(AdminCourseItem item) async {
    final id = item.course.id;
    if (_busyCourseIds.contains(id)) return;
    setState(() => _busyCourseIds.add(id));
    try {
      await ref.read(adminCoursesProvider.notifier).toggleFlagged(item);
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _busyCourseIds.remove(id));
    }
  }

  Future<void> _togglePublished(AdminCourseItem item) async {
    final id = item.course.id;
    if (_busyCourseIds.contains(id)) return;
    setState(() => _busyCourseIds.add(id));
    try {
      await ref.read(adminCoursesProvider.notifier).togglePublished(item);
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _busyCourseIds.remove(id));
    }
  }

  Future<void> _confirmDelete(AdminCourseItem item) async {
    if (_busyCourseIds.contains(item.course.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Course Permanently?'),
        content: Text(
          'Delete "${item.course.title}" by ${item.creatorName}? This permanently removes its modules, lessons, and enrollments.',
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(adminCoursesProvider.notifier)
          .deleteCourse(item.course.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed "${item.course.title}".')),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final coursesAsync = ref.watch(adminCoursesProvider);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All Courses'),
                selected: !_flaggedOnly,
                onSelected: (_) => setState(() => _flaggedOnly = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Flagged Only'),
                selected: _flaggedOnly,
                onSelected: (_) => setState(() => _flaggedOnly = true),
              ),
            ],
          ),
        ),
        Expanded(
          child: coursesAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (error, _) => _AdminErrorView(
              message: error is AppException
                  ? error.message
                  : 'Failed to load courses.',
              onRetry: () => ref.read(adminCoursesProvider.notifier).refresh(),
            ),
            data: (items) {
              final filtered = _flaggedOnly
                  ? items.where((i) => i.course.isFlagged).toList()
                  : items;

              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    _flaggedOnly
                        ? 'No flagged courses right now.'
                        : 'No courses on the platform yet.',
                    style: textTheme.bodyMedium,
                  ),
                );
              }

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () =>
                    ref.read(adminCoursesProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final course = item.course;
                    final isBusy = _busyCourseIds.contains(course.id);

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              course.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'By ${item.creatorName} • Code: ${course.inviteCode} • '
                              '${course.isFree ? 'Free' : 'PKR ${course.pricePkr}'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StudioPillBadge(
                                  label: course.isPublished
                                      ? 'Published'
                                      : 'Unpublished',
                                  variant: course.isPublished
                                      ? StudioBadgeVariant.success
                                      : StudioBadgeVariant.neutral,
                                ),
                                if (course.isFlagged)
                                  const StudioPillBadge(
                                    label: 'Flagged',
                                    variant: StudioBadgeVariant.error,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                  ),
                                  onPressed:
                                      isBusy ? null : () => _toggleFlagged(item),
                                  icon: Icon(
                                    course.isFlagged
                                        ? Icons.flag_outlined
                                        : Icons.flag_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  label: Text(
                                    course.isFlagged ? 'Unflag' : 'Flag',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                  ),
                                  onPressed: isBusy
                                      ? null
                                      : () => _togglePublished(item),
                                  icon: Icon(
                                    course.isPublished
                                        ? Icons.visibility_off_outlined
                                        : Icons.public_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    course.isPublished
                                        ? 'Unpublish'
                                        : 'Publish',
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                  ),
                                  onPressed:
                                      isBusy ? null : () => _confirmDelete(item),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AdminReportsTab extends ConsumerStatefulWidget {
  const _AdminReportsTab();

  @override
  ConsumerState<_AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends ConsumerState<_AdminReportsTab> {
  bool _openOnly = true;
  final Set<String> _busyReportIds = <String>{};

  Future<void> _setReportStatus(
    ModerationReport report,
    ModerationReportStatus status,
  ) async {
    if (_busyReportIds.contains(report.id)) return;
    setState(() => _busyReportIds.add(report.id));
    try {
      await ref.read(adminReportsProvider.notifier).updateStatus(
            report: report,
            targetStatus: status,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report marked as ${status.label}.')),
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
      if (mounted) setState(() => _busyReportIds.remove(report.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(adminReportsProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Open Reports'),
                selected: _openOnly,
                onSelected: (_) => setState(() => _openOnly = true),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('All Reports'),
                selected: !_openOnly,
                onSelected: (_) => setState(() => _openOnly = false),
              ),
            ],
          ),
        ),
        Expanded(
          child: reportsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (error, _) => _AdminErrorView(
              message: error is AppException
                  ? error.message
                  : 'Failed to load moderation reports.',
              onRetry: () => ref.read(adminReportsProvider.notifier).refresh(),
            ),
            data: (reports) {
              final filtered = _openOnly
                  ? reports.where((r) => r.isOpen).toList()
                  : reports;

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 46,
                        color: colors.onSuccessSurface,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _openOnly
                            ? 'No open moderation reports!'
                            : 'No moderation reports submitted yet.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () =>
                    ref.read(adminReportsProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final report = filtered[index];
                    final isReportBusy = _busyReportIds.contains(report.id);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    report.courseTitle ??
                                        'Course ${report.courseId}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleSmall,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StudioPillBadge(
                                  label: report.status.label,
                                  variant: switch (report.status) {
                                    ModerationReportStatus.open =>
                                      StudioBadgeVariant.error,
                                    ModerationReportStatus.reviewed =>
                                      StudioBadgeVariant.coral,
                                    ModerationReportStatus.resolved =>
                                      StudioBadgeVariant.success,
                                    ModerationReportStatus.dismissed =>
                                      StudioBadgeVariant.neutral,
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Reported by ${report.reporterName ?? report.reporterId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(report.reason, style: textTheme.bodyMedium),
                            if (report.isOpen) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                      ),
                                      onPressed: isReportBusy
                                          ? null
                                          : () => _setReportStatus(
                                                report,
                                                ModerationReportStatus
                                                    .dismissed,
                                              ),
                                      child: const Text('Dismiss'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                      ),
                                      onPressed: isReportBusy
                                          ? null
                                          : () => _setReportStatus(
                                                report,
                                                ModerationReportStatus.resolved,
                                              ),
                                      child: const Text('Resolve'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AdminErrorView extends StatelessWidget {
  const _AdminErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;
    return Center(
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
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
