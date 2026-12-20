import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../domain/dashboard_models.dart';
import '../domain/dashboard_repository.dart';

/// Supabase implementation of [DashboardRepository].
class SupabaseDashboardRepository implements DashboardRepository {
  SupabaseDashboardRepository(this._client);

  final SupabaseClient _client;

  static const _profilesTable = 'profiles';
  static const _coursesTable = 'courses';
  static const _enrollmentsTable = 'enrollments';
  static const _inboxTable = 'approval_inbox';
  static const _notificationsTable = 'notifications';

  @override
  Future<CreatorAnalytics> getCreatorAnalytics(String creatorId) async {
    try {
      final courseRows = await _client
          .from(_coursesTable)
          .select('id, is_published')
          .eq('creator_id', creatorId);

      final courses = (courseRows as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final courseIds = courses.map((c) => c['id'] as String).toList();
      final publishedCount =
          courses.where((c) => c['is_published'] == true).length;

      var totalEnrollments = 0;
      var totalRevenuePkr = 0;

      if (courseIds.isNotEmpty) {
        final enrollmentRows = await _client
            .from(_enrollmentsTable)
            .select('amount_paid_pkr')
            .inFilter('course_id', courseIds);

        final enrollments = (enrollmentRows as List<dynamic>)
            .cast<Map<String, dynamic>>();
        totalEnrollments = enrollments.length;
        for (final row in enrollments) {
          totalRevenuePkr += (row['amount_paid_pkr'] as num?)?.toInt() ?? 0;
        }
      }

      final pendingRows = await _client
          .from(_inboxTable)
          .select('id')
          .eq('creator_id', creatorId)
          .eq('status', 'pending');

      return CreatorAnalytics(
        totalEnrollments: totalEnrollments,
        totalRevenuePkr: totalRevenuePkr,
        publishedCourses: publishedCount,
        totalCourses: courses.length,
        pendingInboxCount: (pendingRows as List<dynamic>).length,
      );
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> upgradeUserPlan({
    required String userId,
    required SubscriptionPlan targetPlan,
  }) async {
    try {
      await _client
          .from(_profilesTable)
          .update({'plan': targetPlan.id})
          .eq('id', userId);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<List<AppNotification>> getNotifications(String userId) async {
    try {
      final rows = await _client
          .from(_notificationsTable)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => AppNotification.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _client
          .from(_notificationsTable)
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    try {
      await _client
          .from(_notificationsTable)
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }
}
