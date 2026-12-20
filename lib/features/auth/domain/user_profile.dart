import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';
import 'user_role.dart';

/// Immutable domain model representing a row in `public.profiles`.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.plan,
    required this.aiGenerationsUsed,
    required this.tutorQuestionsUsed,
    required this.isSuspended,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final SubscriptionPlan plan;
  final int aiGenerationsUsed;
  final int tutorQuestionsUsed;
  final bool isSuspended;
  final DateTime createdAt;

  String get displayName =>
      fullName.trim().isNotEmpty ? fullName.trim() : email.split('@').first;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      role: UserRole.fromString((json['role'] as String?) ?? 'student'),
      plan: SubscriptionPlan.fromString((json['plan'] as String?) ?? 'free'),
      aiGenerationsUsed: (json['ai_generations_used'] as num?)?.toInt() ?? 0,
      tutorQuestionsUsed: (json['tutor_questions_used'] as num?)?.toInt() ?? 0,
      isSuspended: (json['is_suspended'] as bool?) ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'role': role.value,
      'plan': plan.id,
      'ai_generations_used': aiGenerationsUsed,
      'tutor_questions_used': tutorQuestionsUsed,
      'is_suspended': isSuspended,
      'created_at': createdAt.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    UserRole? role,
    SubscriptionPlan? plan,
    int? aiGenerationsUsed,
    int? tutorQuestionsUsed,
    bool? isSuspended,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      plan: plan ?? this.plan,
      aiGenerationsUsed: aiGenerationsUsed ?? this.aiGenerationsUsed,
      tutorQuestionsUsed: tutorQuestionsUsed ?? this.tutorQuestionsUsed,
      isSuspended: isSuspended ?? this.isSuspended,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.id == id &&
        other.fullName == fullName &&
        other.email == email &&
        other.role == role &&
        other.plan == plan &&
        other.aiGenerationsUsed == aiGenerationsUsed &&
        other.tutorQuestionsUsed == tutorQuestionsUsed &&
        other.isSuspended == isSuspended &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        fullName,
        email,
        role,
        plan,
        aiGenerationsUsed,
        tutorQuestionsUsed,
        isSuspended,
        createdAt,
      );
}
