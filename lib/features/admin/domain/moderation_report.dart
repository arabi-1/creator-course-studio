import 'package:flutter/foundation.dart';

import '../../courses/domain/course.dart';

/// Lifecycle states matching `public.moderation_reports.status`.
enum ModerationReportStatus {
  open('open', 'Open'),
  reviewed('reviewed', 'Reviewed'),
  resolved('resolved', 'Resolved'),
  dismissed('dismissed', 'Dismissed');

  const ModerationReportStatus(this.value, this.label);

  final String value;
  final String label;

  bool get isClosed =>
      this == ModerationReportStatus.resolved ||
      this == ModerationReportStatus.dismissed;

  static ModerationReportStatus fromString(String value) {
    return ModerationReportStatus.values.firstWhere(
      (status) => status.value == value.toLowerCase(),
      orElse: () => ModerationReportStatus.open,
    );
  }
}

/// Immutable domain model matching `public.moderation_reports`.
@immutable
class ModerationReport {
  const ModerationReport({
    required this.id,
    required this.reporterId,
    required this.courseId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.courseTitle,
    this.reporterName,
  });

  final String id;
  final String reporterId;
  final String courseId;
  final String reason;
  final ModerationReportStatus status;
  final DateTime createdAt;

  /// Optional display enrichments joined for the Admin UI.
  final String? courseTitle;
  final String? reporterName;

  bool get isOpen => status == ModerationReportStatus.open;

  factory ModerationReport.fromJson(Map<String, dynamic> json) {
    return ModerationReport(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      courseId: json['course_id'] as String,
      reason: (json['reason'] as String?) ?? '',
      status: ModerationReportStatus.fromString(
        (json['status'] as String?) ?? 'open',
      ),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      courseTitle: json['course_title'] as String?,
      reporterName: json['reporter_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'course_id': courseId,
      'reason': reason,
      'status': status.value,
      'created_at': createdAt.toIso8601String(),
    };
  }

  ModerationReport copyWith({
    String? id,
    String? reporterId,
    String? courseId,
    String? reason,
    ModerationReportStatus? status,
    DateTime? createdAt,
    String? courseTitle,
    String? reporterName,
  }) {
    return ModerationReport(
      id: id ?? this.id,
      reporterId: reporterId ?? this.reporterId,
      courseId: courseId ?? this.courseId,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      courseTitle: courseTitle ?? this.courseTitle,
      reporterName: reporterName ?? this.reporterName,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ModerationReport &&
        other.id == id &&
        other.reporterId == reporterId &&
        other.courseId == courseId &&
        other.reason == reason &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.courseTitle == courseTitle &&
        other.reporterName == reporterName;
  }

  @override
  int get hashCode => Object.hash(
        id,
        reporterId,
        courseId,
        reason,
        status,
        createdAt,
        courseTitle,
        reporterName,
      );
}

/// Course paired with creator name/email for the Admin Courses moderation tab.
@immutable
class AdminCourseItem {
  const AdminCourseItem({
    required this.course,
    required this.creatorName,
    required this.creatorEmail,
  });

  final Course course;
  final String creatorName;
  final String creatorEmail;

  AdminCourseItem copyWith({
    Course? course,
    String? creatorName,
    String? creatorEmail,
  }) {
    return AdminCourseItem(
      course: course ?? this.course,
      creatorName: creatorName ?? this.creatorName,
      creatorEmail: creatorEmail ?? this.creatorEmail,
    );
  }
}
