import 'package:flutter/foundation.dart';

/// Immutable domain model matching `public.courses`.
@immutable
class Course {
  const Course({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.description,
    required this.pricePkr,
    required this.inviteCode,
    this.thumbnailUrl,
    required this.isPublished,
    required this.isFlagged,
    required this.createdAt,
  });

  final String id;
  final String creatorId;
  final String title;
  final String description;
  final int pricePkr;
  final String inviteCode;
  final String? thumbnailUrl;
  final bool isPublished;
  final bool isFlagged;
  final DateTime createdAt;

  bool get isFree => pricePkr <= 0;

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'] as String,
      creatorId: json['creator_id'] as String,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      pricePkr: (json['price_pkr'] as num?)?.toInt() ?? 0,
      inviteCode: (json['invite_code'] as String?) ?? '',
      thumbnailUrl: json['thumbnail_url'] as String?,
      isPublished: (json['is_published'] as bool?) ?? false,
      isFlagged: (json['is_flagged'] as bool?) ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'creator_id': creatorId,
      'title': title,
      'description': description,
      'price_pkr': pricePkr,
      'invite_code': inviteCode,
      'thumbnail_url': thumbnailUrl,
      'is_published': isPublished,
      'is_flagged': isFlagged,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Course copyWith({
    String? id,
    String? creatorId,
    String? title,
    String? description,
    int? pricePkr,
    String? inviteCode,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
    bool? isFlagged,
    DateTime? createdAt,
  }) {
    return Course(
      id: id ?? this.id,
      creatorId: creatorId ?? this.creatorId,
      title: title ?? this.title,
      description: description ?? this.description,
      pricePkr: pricePkr ?? this.pricePkr,
      inviteCode: inviteCode ?? this.inviteCode,
      thumbnailUrl:
          clearThumbnailUrl ? null : (thumbnailUrl ?? this.thumbnailUrl),
      isPublished: isPublished ?? this.isPublished,
      isFlagged: isFlagged ?? this.isFlagged,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Course &&
        other.id == id &&
        other.creatorId == creatorId &&
        other.title == title &&
        other.description == description &&
        other.pricePkr == pricePkr &&
        other.inviteCode == inviteCode &&
        other.thumbnailUrl == thumbnailUrl &&
        other.isPublished == isPublished &&
        other.isFlagged == isFlagged &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        creatorId,
        title,
        description,
        pricePkr,
        inviteCode,
        thumbnailUrl,
        isPublished,
        isFlagged,
        createdAt,
      );
}
