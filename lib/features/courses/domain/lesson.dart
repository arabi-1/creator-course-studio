import 'package:flutter/foundation.dart';

/// Immutable domain model matching `public.lessons`.
@immutable
class Lesson {
  const Lesson({
    required this.id,
    required this.moduleId,
    required this.title,
    this.videoUrl,
    required this.durationSeconds,
    this.transcript,
    this.summary,
    required this.isPublished,
    required this.orderIndex,
  });

  final String id;
  final String moduleId;
  final String title;
  final String? videoUrl;
  final int durationSeconds;
  final String? transcript;
  final String? summary;
  final bool isPublished;
  final int orderIndex;

  bool get hasVideo => videoUrl != null && videoUrl!.trim().isNotEmpty;

  String get formattedDuration {
    if (durationSeconds <= 0) return '0:00';
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'] as String,
      moduleId: json['module_id'] as String,
      title: (json['title'] as String?) ?? '',
      videoUrl: json['video_url'] as String?,
      durationSeconds: (json['duration_seconds'] as num?)?.toInt() ?? 0,
      transcript: json['transcript'] as String?,
      summary: json['summary'] as String?,
      isPublished: (json['is_published'] as bool?) ?? false,
      orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'module_id': moduleId,
      'title': title,
      'video_url': videoUrl,
      'duration_seconds': durationSeconds,
      'transcript': transcript,
      'summary': summary,
      'is_published': isPublished,
      'order_index': orderIndex,
    };
  }

  Lesson copyWith({
    String? id,
    String? moduleId,
    String? title,
    String? videoUrl,
    bool clearVideoUrl = false,
    int? durationSeconds,
    String? transcript,
    bool clearTranscript = false,
    String? summary,
    bool clearSummary = false,
    bool? isPublished,
    int? orderIndex,
  }) {
    return Lesson(
      id: id ?? this.id,
      moduleId: moduleId ?? this.moduleId,
      title: title ?? this.title,
      videoUrl: clearVideoUrl ? null : (videoUrl ?? this.videoUrl),
      durationSeconds: durationSeconds ?? this.durationSeconds,
      transcript: clearTranscript ? null : (transcript ?? this.transcript),
      summary: clearSummary ? null : (summary ?? this.summary),
      isPublished: isPublished ?? this.isPublished,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Lesson &&
        other.id == id &&
        other.moduleId == moduleId &&
        other.title == title &&
        other.videoUrl == videoUrl &&
        other.durationSeconds == durationSeconds &&
        other.transcript == transcript &&
        other.summary == summary &&
        other.isPublished == isPublished &&
        other.orderIndex == orderIndex;
  }

  @override
  int get hashCode => Object.hash(
        id,
        moduleId,
        title,
        videoUrl,
        durationSeconds,
        transcript,
        summary,
        isPublished,
        orderIndex,
      );
}
