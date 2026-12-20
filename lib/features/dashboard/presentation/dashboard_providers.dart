import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_dashboard_repository.dart';
import '../domain/dashboard_models.dart';
import '../domain/dashboard_repository.dart';

class _UnconfiguredDashboardRepository implements DashboardRepository {
  const _UnconfiguredDashboardRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define-from-file=.env.',
  );

  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async =>
      CreatorAnalytics.empty;

  @override
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  }) async =>
      throw _configError;

  @override
  Future<List<AppNotification>> getNotifications(String userId) async =>
      const [];

  @override
  Future<void> markNotificationRead(String notificationId) async {}

  @override
  Future<void> markAllNotificationsRead(String userId) async {}
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredDashboardRepository();
  }
  return SupabaseDashboardRepository(ref.watch(supabaseClientProvider));
});

/// Creator analytics + simulated PKR plan upgrade actions.
final creatorAnalyticsProvider =
    AsyncNotifierProvider<CreatorAnalyticsController, CreatorAnalytics>(
  CreatorAnalyticsController.new,
);

class CreatorAnalyticsController extends AsyncNotifier<CreatorAnalytics> {
  DashboardRepository get _repo => ref.read(dashboardRepositoryProvider);

  @override
  Future<CreatorAnalytics> build() async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return CreatorAnalytics.empty;
    return ref.watch(dashboardRepositoryProvider).getCreatorAnalytics(profile.id);
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getCreatorAnalytics(profile.id));
  }

  /// Simulated PKR plan upgrade: updates `profiles.plan` and refreshes profile.
  Future<void> upgradePlan(SubscriptionPlan targetPlan) async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) {
      throw const AppAuthException('Please sign in to change your plan.');
    }

    await _repo.upgradeUserPlan(
      userId: profile.id,
      targetPlan: targetPlan,
    );
    await ref.read(authControllerProvider.notifier).refreshProfile();
  }
}

/// Manages in-app notifications for both Creator and Student accounts.
final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(
  NotificationsController.new,
);

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  DashboardRepository get _repo => ref.read(dashboardRepositoryProvider);

  @override
  Future<List<AppNotification>> build() async {
    final profile = ref.watch(authControllerProvider).valueOrNull;
    if (profile == null) return const [];
    return ref.watch(dashboardRepositoryProvider).getNotifications(profile.id);
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getNotifications(profile.id));
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    await _repo.markNotificationRead(notification.id);
    final current = state.valueOrNull ?? const <AppNotification>[];
    state = AsyncData([
      for (final item in current)
        if (item.id == notification.id) item.copyWith(isRead: true) else item,
    ]);
  }

  Future<void> markAllRead() async {
    final profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) return;
    await _repo.markAllNotificationsRead(profile.id);
    final current = state.valueOrNull ?? const <AppNotification>[];
    state = AsyncData([
      for (final item in current) item.copyWith(isRead: true),
    ]);
  }
}

/// Unread notification count displayed on the AppBar bell badge.
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsProvider).valueOrNull ?? const [];
  return notifications.where((n) => !n.isRead).length;
});
