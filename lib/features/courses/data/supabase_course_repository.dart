import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../domain/course.dart';
import '../domain/course_aggregates.dart';
import '../domain/course_repository.dart';
import '../domain/lesson.dart';
import '../domain/module.dart';
import '../domain/plan_quota_validator.dart';

/// Supabase-backed implementation of [CourseRepository].
class SupabaseCourseRepository implements CourseRepository {
  SupabaseCourseRepository(this._client);

  final SupabaseClient _client;

  static const _profilesTable = 'profiles';
  static const _coursesTable = 'courses';
  static const _modulesTable = 'modules';
  static const _lessonsTable = 'lessons';
  static const _mediaBucket = 'course-media';

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async {
    try {
      final rows = await _client
          .from(_coursesTable)
          .select()
          .eq('creator_id', creatorId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => Course.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<CourseDetail> getCourseDetail(String courseId) async {
    try {
      final courseData = await _client
          .from(_coursesTable)
          .select()
          .eq('id', courseId)
          .single();

      final course = Course.fromJson(courseData);

      final moduleRows = await _client
          .from(_modulesTable)
          .select()
          .eq('course_id', courseId)
          .order('order_index', ascending: true);

      final modules = (moduleRows as List<dynamic>)
          .map((row) => Module.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);

      if (modules.isEmpty) {
        return CourseDetail(course: course, modules: const []);
      }

      final moduleIds = modules.map((m) => m.id).toList(growable: false);
      final lessonRows = await _client
          .from(_lessonsTable)
          .select()
          .inFilter('module_id', moduleIds)
          .order('order_index', ascending: true);

      final lessonsByModule = <String, List<Lesson>>{};
      for (final raw in lessonRows as List<dynamic>) {
        final lesson = Lesson.fromJson(raw as Map<String, dynamic>);
        lessonsByModule.putIfAbsent(lesson.moduleId, () => []).add(lesson);
      }

      final modulesWithLessons = modules
          .map(
            (module) => ModuleWithLessons(
              module: module,
              lessons: List<Lesson>.unmodifiable(
                lessonsByModule[module.id] ?? const <Lesson>[],
              ),
            ),
          )
          .toList(growable: false);

      return CourseDetail(course: course, modules: modulesWithLessons);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) async {
    try {
      // 1. Fetch creator plan & existing course count to enforce SubscriptionPlan limit.
      final profileRow = await _client
          .from(_profilesTable)
          .select('plan')
          .eq('id', creatorId)
          .single();
      final plan = SubscriptionPlan.fromString(
        (profileRow['plan'] as String?) ?? 'free',
      );

      final existingCourses = await _client
          .from(_coursesTable)
          .select('id')
          .eq('creator_id', creatorId);
      final existingCount = (existingCourses as List<dynamic>).length;

      PlanQuotaValidator.validateCourseCreation(
        plan: plan,
        existingCourseCount: existingCount,
      );

      // 2. Insert with a unique 8-character uppercase invite_code (retry on rare collision).
      const maxAttempts = 5;
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        final inviteCode = PlanQuotaValidator.generateInviteCode();
        try {
          final inserted = await _client
              .from(_coursesTable)
              .insert({
                'creator_id': creatorId,
                'title': title.trim(),
                'description': description.trim(),
                'price_pkr': pricePkr < 0 ? 0 : pricePkr,
                'invite_code': inviteCode,
                'thumbnail_url':
                    thumbnailUrl?.trim().isNotEmpty == true ? thumbnailUrl!.trim() : null,
                'is_published': isPublished,
              })
              .select()
              .single();

          return Course.fromJson(inserted);
        } on PostgrestException catch (error) {
          final isUniqueViolation = error.code == '23505' &&
              error.message.toLowerCase().contains('invite_code');
          if (!isUniqueViolation || attempt == maxAttempts - 1) {
            rethrow;
          }
        }
      }

      throw const AppException(
        'Could not generate a unique invite code. Please try again.',
      );
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (title != null) updates['title'] = title.trim();
      if (description != null) updates['description'] = description.trim();
      if (pricePkr != null) updates['price_pkr'] = pricePkr < 0 ? 0 : pricePkr;
      if (clearThumbnailUrl) {
        updates['thumbnail_url'] = null;
      } else if (thumbnailUrl != null) {
        updates['thumbnail_url'] =
            thumbnailUrl.trim().isNotEmpty ? thumbnailUrl.trim() : null;
      }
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
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  }) async {
    try {
      final inserted = await _client
          .from(_modulesTable)
          .insert({
            'course_id': courseId,
            'title': title.trim(),
            'order_index': orderIndex,
          })
          .select()
          .single();

      return Module.fromJson(inserted);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Module> updateModule({
    required String moduleId,
    String? title,
    int? orderIndex,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (title != null) updates['title'] = title.trim();
      if (orderIndex != null) updates['order_index'] = orderIndex;

      final updated = await _client
          .from(_modulesTable)
          .update(updates)
          .eq('id', moduleId)
          .select()
          .single();

      return Module.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> deleteModule(String moduleId) async {
    try {
      await _client.from(_modulesTable).delete().eq('id', moduleId);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Lesson> createLesson({
    required String moduleId,
    required String title,
    String? videoUrl,
    int durationSeconds = 0,
    String? transcript,
    String? summary,
    bool isPublished = true,
    required int orderIndex,
  }) async {
    try {
      final inserted = await _client
          .from(_lessonsTable)
          .insert({
            'module_id': moduleId,
            'title': title.trim(),
            'video_url':
                videoUrl?.trim().isNotEmpty == true ? videoUrl!.trim() : null,
            'duration_seconds': durationSeconds < 0 ? 0 : durationSeconds,
            'transcript': transcript?.trim().isNotEmpty == true
                ? transcript!.trim()
                : null,
            'summary':
                summary?.trim().isNotEmpty == true ? summary!.trim() : null,
            'is_published': isPublished,
            'order_index': orderIndex,
          })
          .select()
          .single();

      return Lesson.fromJson(inserted);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<Lesson> updateLesson({
    required String lessonId,
    String? title,
    String? videoUrl,
    bool clearVideoUrl = false,
    int? durationSeconds,
    String? transcript,
    String? summary,
    bool? isPublished,
    int? orderIndex,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (title != null) updates['title'] = title.trim();
      if (clearVideoUrl) {
        updates['video_url'] = null;
      } else if (videoUrl != null) {
        updates['video_url'] =
            videoUrl.trim().isNotEmpty ? videoUrl.trim() : null;
      }
      if (durationSeconds != null) {
        updates['duration_seconds'] = durationSeconds < 0 ? 0 : durationSeconds;
      }
      if (transcript != null) {
        updates['transcript'] =
            transcript.trim().isNotEmpty ? transcript.trim() : null;
      }
      if (summary != null) {
        updates['summary'] = summary.trim().isNotEmpty ? summary.trim() : null;
      }
      if (isPublished != null) updates['is_published'] = isPublished;
      if (orderIndex != null) updates['order_index'] = orderIndex;

      final updated = await _client
          .from(_lessonsTable)
          .update(updates)
          .eq('id', lessonId)
          .select()
          .single();

      return Lesson.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> deleteLesson(String lessonId) async {
    try {
      await _client.from(_lessonsTable).delete().eq('id', lessonId);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) async {
    try {
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storagePath = '$folder/${timestamp}_$safeName';

      await _client.storage.from(_mediaBucket).uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType ?? _inferContentType(safeName),
              upsert: true,
            ),
          );

      return _client.storage.from(_mediaBucket).getPublicUrl(storagePath);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  String _inferContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.mov')) return 'video/quicktime';
    if (lower.endsWith('.webm')) return 'video/webm';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }
}
