import 'package:flutter/foundation.dart';

/// Immutable domain model matching `public.enrollments`.
@immutable
class Enrollment {
  const Enrollment({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.amountPaidPkr,
    required this.enrolledAt,
  });

  final String id;
  final String courseId;
  final String studentId;
  final int amountPaidPkr;
  final DateTime enrolledAt;

  factory Enrollment.fromJson(Map<String, dynamic> json) {
    return Enrollment(
      id: json['id'] as String,
      courseId: json['course_id'] as String,
      studentId: json['student_id'] as String,
      amountPaidPkr: (json['amount_paid_pkr'] as num?)?.toInt() ?? 0,
      enrolledAt: json['enrolled_at'] != null
          ? DateTime.tryParse(json['enrolled_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_id': courseId,
      'student_id': studentId,
      'amount_paid_pkr': amountPaidPkr,
      'enrolled_at': enrolledAt.toIso8601String(),
    };
  }

  Enrollment copyWith({
    String? id,
    String? courseId,
    String? studentId,
    int? amountPaidPkr,
    DateTime? enrolledAt,
  }) {
    return Enrollment(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      studentId: studentId ?? this.studentId,
      amountPaidPkr: amountPaidPkr ?? this.amountPaidPkr,
      enrolledAt: enrolledAt ?? this.enrolledAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Enrollment &&
        other.id == id &&
        other.courseId == courseId &&
        other.studentId == studentId &&
        other.amountPaidPkr == amountPaidPkr &&
        other.enrolledAt == enrolledAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, courseId, studentId, amountPaidPkr, enrolledAt);
}
