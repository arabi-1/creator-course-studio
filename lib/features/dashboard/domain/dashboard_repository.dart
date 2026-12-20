import '../../../../core/constants/app_constants.dart';
import 'dashboard_models.dart';

/// Contract for Creator Dashboard analytics, simulated PKR plan upgrades,
/// and in-app notifications.
abstract interface class DashboardRepository {
  /// Aggregates course counts, enrollments, PKR revenue, and pending inbox count.
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId);

  /// Updates `profiles.plan` for simulated PKR subscription upgrades.
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  });

  /// Lists in-app notifications for [userId], newest first.
  Future<List<AppNotification>> getNotifications(String userId);

  /// Marks a single notification as read.
  Future<void> markNotificationRead(String notificationId);

  /// Marks all unread notifications for [userId] as read.
  Future<void> markAllNotificationsRead(String userId);
}
