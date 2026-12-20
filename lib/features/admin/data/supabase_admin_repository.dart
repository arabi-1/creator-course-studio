import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../../auth/domain/user_profile.dart';
import '../../courses/domain/course.dart';
import '../domain/admin_repository.dart';
import '../domain/moderation_report.dart';

/// Supabase implementation of [AdminRepository] backed by `public.is_admin()` RLS.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  static const _profilesTable = 'profiles';
  static const _coursesTable = 'courses';
  static const _reportsTable = 'moderation_reports';

  @override
  Future<List<UserProfile>> getAllProfiles() async {
    try {
      final rows = await _client
          .from(_profilesTable)
          .select()
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => UserProfile.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) async {
    try {
      final updated = await _client
          .from(_profilesTable)
          .update({'is_suspended': isSuspended})
          .eq('id', userId)
          .select()
          .single();

      return UserProfile.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<List<AdminCourseItem>> getAllCourses() async {
    try {
      final courseRows = await _client
          .from(_coursesTable)
          .select()
          .order('created_at', ascending: false);

      final courses = (courseRows as List<dynamic>)
          .map((row) => Course.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);

      if (courses.isEmpty) return const [];

      final creatorIds = courses.map((c) => c.creatorId).toSet().toList();
      final creatorRows = await _client
          .from(_profilesTable)
          .select('id, full_name, email')
          .inFilter('id', creatorIds);

      final creatorsById = <String, Map<String, dynamic>>{
        for (final raw in creatorRows as List<dynamic>)
          (raw as Map<String, dynamic>)['id'] as String: raw,
      };

      return courses.map((course) {
        final creator = creatorsById[course.creatorId];
        final email = (creator?['email'] as String?) ?? '';
        final fullName = (creator?['full_name'] as String?)?.trim() ?? '';
        return AdminCourseItem(
          course: course,
          creatorName: fullName.isNotEmpty ? fullName : email,
          creatorEmail: email,
        );
      }).toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Course> updateCourseModeration({
    required String courseId,
    bool? isFlagged,
    bool? isPublished,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (isFlagged != null) updates['is_flagged'] = isFlagged;
      if (isPublished != null) updates['is_published'] = isPublished;

      final updated = await _client
          .from(_coursesTable)
          .update(updates)
          .eq('id', courseId)
          .select()
          .single();

      return Course.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> deleteCourse(String courseId) async {
    try {
      await _client.from(_coursesTable).delete().eq('id', courseId);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<List<ModerationReport>> getModerationReports() async {
    try {
      final rows = await _client
          .from(_reportsTable)
          .select()
          .order('created_at', ascending: false);

      final reports = (rows as List<dynamic>)
          .map((row) => ModerationReport.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);

      if (reports.isEmpty) return const [];

      final courseIds = reports.map((r) => r.courseId).toSet().toList();
      final reporterIds = reports.map((r) => r.reporterId).toSet().toList();

      final courseRows = await _client
          .from(_coursesTable)
          .select('id, title')
          .inFilter('id', courseIds);
      final courseTitles = <String, String>{
        for (final raw in courseRows as List<dynamic>)
          (raw as Map<String, dynamic>)['id'] as String:
              (raw['title'] as String?) ?? '',
      };

      final reporterRows = await _client
          .from(_profilesTable)
          .select('id, full_name, email')
          .inFilter('id', reporterIds);
      final reporterNames = <String, String>{
        for (final raw in reporterRows as List<dynamic>)
          (raw as Map<String, dynamic>)['id'] as String:
              ((raw['full_name'] as String?)?.trim().isNotEmpty == true)
                  ? (raw['full_name'] as String).trim()
                  : ((raw['email'] as String?) ?? ''),
      };

      return reports
          .map(
            (report) => report.copyWith(
              courseTitle: courseTitles[report.courseId],
              reporterName: reporterNames[report.reporterId],
            ),
          )
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<ModerationReport> updateReportStatus({
    required String reportId,
    required ModerationReportStatus status,
  }) async {
    try {
      final updated = await _client
          .from(_reportsTable)
          .update({'status': status.value})
          .eq('id', reportId)
          .select()
          .single();

      return ModerationReport.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }
}
