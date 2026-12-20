import 'dart:typed_data';

import 'course.dart';
import 'course_aggregates.dart';
import 'lesson.dart';
import 'module.dart';

/// Contract for creator Course, Module, Lesson CRUD & Supabase Storage uploads.
abstract interface class CourseRepository {
  /// Lists all courses owned by [creatorId], newest first.
  Future<List<Course>> getCreatorCourses(String creatorId);

  /// Fetches a single course along with its ordered modules and lessons.
  Future<CourseDetail> getCourseDetail(String courseId);

  /// Creates a course for [creatorId], enforcing the creator's plan course limit
  /// and auto-generating a unique 8-character uppercase `invite_code`.
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  });

  /// Updates an existing course's metadata or publish state.
  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  });

  /// Deletes a course and its cascaded modules/lessons.
  Future<void> deleteCourse(String courseId);

  /// Creates a module inside [courseId].
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  });

  /// Updates a module's title or order.
  Future<Module> updateModule({
    required String moduleId,
    String? title,
    int? orderIndex,
  });

  /// Deletes a module and its cascaded lessons.
  Future<void> deleteModule(String moduleId);

  /// Creates a lesson inside [moduleId].
  Future<Lesson> createLesson({
    required String moduleId,
    required String title,
    String? videoUrl,
    int durationSeconds = 0,
    String? transcript,
    String? summary,
    bool isPublished = true,
    required int orderIndex,
  });

  /// Updates a lesson's fields (video, transcript, summary, publish state, etc.).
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
  });

  /// Deletes a lesson.
  Future<void> deleteLesson(String lessonId);

  /// Uploads a media file (video or thumbnail) to the `course-media` bucket
  /// and returns its public URL.
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  });
}
