import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';

/// Generation modes supported by the `genai-studio` Edge Function.
enum GenAiStudioMode {
  outline('outline', 'Course Outline'),
  summary('summary', 'Lesson Summary'),
  quiz('quiz', 'MCQ Quiz'),
  promoCaption('promo_caption', 'Promo Caption');

  const GenAiStudioMode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static GenAiStudioMode fromString(String value) {
    return GenAiStudioMode.values.firstWhere(
      (mode) => mode.apiValue == value.toLowerCase(),
      orElse: () => GenAiStudioMode.outline,
    );
  }
}

/// Server-returned monthly AI or Tutor quota snapshot after an Edge Function call.
@immutable
class QuotaUsage {
  const QuotaUsage({
    required this.used,
    required this.limit,
    required this.plan,
  });

  final int used;
  final int limit;
  final SubscriptionPlan plan;

  int get remaining => (limit - used).clamp(0, limit);

  factory QuotaUsage.fromJson(Map<String, dynamic> json) {
    return QuotaUsage(
      used: (json['used'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 0,
      plan: SubscriptionPlan.fromString((json['plan'] as String?) ?? 'free'),
    );
  }

  Map<String, dynamic> toJson() => {
        'used': used,
        'limit': limit,
        'plan': plan.id,
      };
}

/// Typed response from the `genai-studio` Edge Function.
@immutable
class GenAiStudioResult {
  const GenAiStudioResult({
    required this.approvalId,
    required this.mode,
    required this.draft,
    this.quota,
  });

  final String approvalId;
  final GenAiStudioMode mode;
  final Map<String, dynamic> draft;
  final QuotaUsage? quota;

  factory GenAiStudioResult.fromJson(Map<String, dynamic> json) {
    return GenAiStudioResult(
      approvalId: (json['approval_id'] as String?) ?? '',
      mode: GenAiStudioMode.fromString((json['mode'] as String?) ?? 'outline'),
      draft: Map<String, dynamic>.from(
        (json['draft'] as Map?) ?? const <String, dynamic>{},
      ),
      quota: json['quota'] is Map<String, dynamic>
          ? QuotaUsage.fromJson(json['quota'] as Map<String, dynamic>)
          : null,
    );
  }
}
