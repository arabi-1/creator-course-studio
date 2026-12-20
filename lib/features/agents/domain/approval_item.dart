import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_exception.dart';

/// Agent types matching `public.approval_inbox.agent_type`.
enum ApprovalAgentType {
  courseBuilder('course_builder', 'Course Builder'),
  genaiStudio('genai_studio', 'GenAI Studio'),
  tutorEscalation('tutor_escalation', 'Tutor Escalation'),
  engagement('engagement', 'Engagement');

  const ApprovalAgentType(this.value, this.label);

  final String value;
  final String label;

  static ApprovalAgentType fromString(String value) {
    return ApprovalAgentType.values.firstWhere(
      (type) => type.value == value.toLowerCase(),
      orElse: () => ApprovalAgentType.genaiStudio,
    );
  }
}

/// Lifecycle states matching `public.approval_inbox.status`.
enum ApprovalStatus {
  pending('pending', 'Pending'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected');

  const ApprovalStatus(this.value, this.label);

  final String value;
  final String label;

  static ApprovalStatus fromString(String value) {
    return ApprovalStatus.values.firstWhere(
      (status) => status.value == value.toLowerCase(),
      orElse: () => ApprovalStatus.pending,
    );
  }
}

/// Immutable model matching `public.approval_inbox`.
@immutable
class ApprovalItem {
  const ApprovalItem({
    required this.id,
    required this.creatorId,
    required this.courseId,
    this.lessonId,
    required this.agentType,
    required this.title,
    required this.payload,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String creatorId;
  final String courseId;
  final String? lessonId;
  final ApprovalAgentType agentType;
  final String title;
  final Map<String, dynamic> payload;
  final ApprovalStatus status;
  final DateTime createdAt;

  bool get isPending => status == ApprovalStatus.pending;

  factory ApprovalItem.fromJson(Map<String, dynamic> json) {
    return ApprovalItem(
      id: json['id'] as String,
      creatorId: json['creator_id'] as String,
      courseId: json['course_id'] as String,
      lessonId: json['lesson_id'] as String?,
      agentType: ApprovalAgentType.fromString(
        (json['agent_type'] as String?) ?? 'genai_studio',
      ),
      title: (json['title'] as String?) ?? '',
      payload: Map<String, dynamic>.from(
        (json['payload'] as Map?) ?? const <String, dynamic>{},
      ),
      status: ApprovalStatus.fromString(
        (json['status'] as String?) ?? 'pending',
      ),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'creator_id': creatorId,
      'course_id': courseId,
      'lesson_id': lessonId,
      'agent_type': agentType.value,
      'title': title,
      'payload': payload,
      'status': status.value,
      'created_at': createdAt.toIso8601String(),
    };
  }

  ApprovalItem copyWith({
    String? id,
    String? creatorId,
    String? courseId,
    String? lessonId,
    ApprovalAgentType? agentType,
    String? title,
    Map<String, dynamic>? payload,
    ApprovalStatus? status,
    DateTime? createdAt,
  }) {
    return ApprovalItem(
      id: id ?? this.id,
      creatorId: creatorId ?? this.creatorId,
      courseId: courseId ?? this.courseId,
      lessonId: lessonId ?? this.lessonId,
      agentType: agentType ?? this.agentType,
      title: title ?? this.title,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Pure Human-in-the-Loop state machine enforcing valid transitions for
/// [ApprovalItem] items before persisting to Supabase.
class ApprovalStateMachine {
  const ApprovalStateMachine._();

  /// Only `pending` items may transition to `approved` or `rejected`.
  static bool canTransition({
    required ApprovalStatus from,
    required ApprovalStatus to,
  }) {
    if (from != ApprovalStatus.pending) return false;
    return to == ApprovalStatus.approved || to == ApprovalStatus.rejected;
  }

  /// Validates and applies a status transition (and optional edited payload).
  /// Throws [AppException] if the transition is invalid.
  static ApprovalItem transition({
    required ApprovalItem item,
    required ApprovalStatus targetStatus,
    Map<String, dynamic>? editedPayload,
  }) {
    if (!canTransition(from: item.status, to: targetStatus)) {
      throw AppException(
        'Cannot change an inbox item from "${item.status.label}" to '
        '"${targetStatus.label}". Only pending drafts can be reviewed.',
        code: 'invalid_approval_transition',
      );
    }

    return item.copyWith(
      status: targetStatus,
      payload: editedPayload != null
          ? Map<String, dynamic>.unmodifiable(editedPayload)
          : item.payload,
    );
  }
}
