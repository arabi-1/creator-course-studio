import 'package:flutter/foundation.dart';

/// Immutable domain model matching `public.modules`.
@immutable
class Module {
  const Module({
    required this.id,
    required this.courseId,
    required this.title,
    required this.orderIndex,
  });

  final String id;
  final String courseId;
  final String title;
  final int orderIndex;

  factory Module.fromJson(Map<String, dynamic> json) {
    return Module(
      id: json['id'] as String,
      courseId: json['course_id'] as String,
      title: (json['title'] as String?) ?? '',
      orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_id': courseId,
      'title': title,
      'order_index': orderIndex,
    };
  }

  Module copyWith({
    String? id,
    String? courseId,
    String? title,
    int? orderIndex,
  }) {
    return Module(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Module &&
        other.id == id &&
        other.courseId == courseId &&
        other.title == title &&
        other.orderIndex == orderIndex;
  }

  @override
  int get hashCode => Object.hash(id, courseId, title, orderIndex);
}
