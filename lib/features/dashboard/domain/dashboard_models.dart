import 'package:flutter/foundation.dart';

/// Aggregated creator metrics displayed on the Creator Studio Dashboard.
@immutable
class CreatorAnalytics {
  const CreatorAnalytics({
    required this.totalEnrollments,
    required this.totalRevenuePkr,
    required this.publishedCourses,
    required this.totalCourses,
    required this.pendingInboxCount,
  });

  static const empty = CreatorAnalytics(
    totalEnrollments: 0,
    totalRevenuePkr: 0,
    publishedCourses: 0,
    totalCourses: 0,
    pendingInboxCount: 0,
  );

  final int totalEnrollments;
  final int totalRevenuePkr;
  final int publishedCourses;
  final int totalCourses;
  final int pendingInboxCount;
}

/// Immutable model matching `public.notifications`.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
