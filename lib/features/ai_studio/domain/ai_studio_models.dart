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

  static int _safeInt(Object? raw) {
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim()) ?? 0;
    return 0;
  }

  factory QuotaUsage.fromJson(Map<String, dynamic> json) {
    return QuotaUsage(
      used: _safeInt(json['used']),
      limit: _safeInt(json['limit']),
      plan: SubscriptionPlan.fromString(
        json['plan'] is String ? json['plan'] as String : 'free',
      ),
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
    final rawDraft = json['draft'];
    final safeDraft = rawDraft is Map
        ? Map<String, dynamic>.from(rawDraft)
        : const <String, dynamic>{};
    final rawQuota = json['quota'];

    return GenAiStudioResult(
      approvalId: json['approval_id'] is String
          ? json['approval_id'] as String
          : '',
      mode: GenAiStudioMode.fromString(
        json['mode'] is String ? json['mode'] as String : 'outline',
      ),
      draft: safeDraft,
      quota: rawQuota is Map
          ? QuotaUsage.fromJson(Map<String, dynamic>.from(rawQuota))
          : null,
    );
  }
}
