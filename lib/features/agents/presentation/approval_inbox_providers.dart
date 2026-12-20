import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../courses/presentation/courses_providers.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../data/supabase_approval_inbox_repository.dart';
import '../domain/approval_inbox_repository.dart';
import '../domain/approval_item.dart';

class _UnconfiguredApprovalInboxRepository implements ApprovalInboxRepository {
  const _UnconfiguredApprovalInboxRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async =>
      const [];

  @override
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) async =>
      throw _configError;

  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) async =>
      throw _configError;
}

final approvalInboxRepositoryProvider = Provider<ApprovalInboxRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredApprovalInboxRepository();
  }
  return SupabaseApprovalInboxRepository(ref.watch(supabaseClientProvider));
});

final approvalInboxProvider =
    AsyncNotifierProvider<ApprovalInboxController, List<ApprovalItem>>(
  ApprovalInboxController.new,
);

class ApprovalInboxController extends AsyncNotifier<List<ApprovalItem>> {
  ApprovalInboxRepository get _repo =>
      ref.read(approvalInboxRepositoryProvider);

  @override
  Future<List<ApprovalItem>> build() async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const [];
    return ref
        .watch(approvalInboxRepositoryProvider)
        .getCreatorInbox(profile.id);
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getCreatorInbox(profile.id));
  }

  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) async {
    final updated = await _repo.approveItem(
      item: item,
      editedPayload: editedPayload,
    );

    final current = state.valueOrNull ?? const <ApprovalItem>[];
    state = AsyncData([
      for (final existing in current)
        if (existing.id == updated.id) updated else existing,
    ]);

    ref.invalidate(creatorAnalyticsProvider);
    ref.invalidate(courseDetailProvider(item.courseId));
    return updated;
  }

  Future<ApprovalItem> rejectItem(ApprovalItem item) async {
    final updated = await _repo.rejectItem(item);
    final current = state.valueOrNull ?? const <ApprovalItem>[];
    state = AsyncData([
      for (final existing in current)
        if (existing.id == updated.id) updated else existing,
    ]);

    ref.invalidate(creatorAnalyticsProvider);
    return updated;
  }
}
