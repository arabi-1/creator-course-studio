import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/features/agents/domain/agent_models.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/ai_studio/domain/ai_studio_models.dart';
import 'package:creator_course_studio/features/courses/domain/plan_quota_validator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AI Tutor & AI Generation monthly quota logic', () {
    test('computes remaining tutor questions across Free, Creator, and Pro tiers',
        () {
      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.free,
          used: 0,
        ),
        50,
      );
      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.free,
          used: 49,
        ),
        1,
      );
      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.free,
          used: 50,
        ),
        0,
      );
      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.free,
          used: 65,
        ),
        0,
      );
      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.free,
          used: -5,
        ),
        50,
      );

      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.creator,
          used: 250,
        ),
        750,
      );
      expect(
        PlanQuotaValidator.remainingTutorQuestions(
          plan: SubscriptionPlan.pro,
          used: 1200,
        ),
        3800,
      );
    });

    test('throws QuotaExceededException at 50/50 tutor questions on Free plan',
        () {
      expect(
        PlanQuotaValidator.canAskTutorQuestion(
          plan: SubscriptionPlan.free,
          used: 49,
        ),
        isTrue,
      );
      expect(
        PlanQuotaValidator.canAskTutorQuestion(
          plan: SubscriptionPlan.free,
          used: 50,
        ),
        isFalse,
      );
      expect(
        () => PlanQuotaValidator.validateTutorQuestionQuota(
          plan: SubscriptionPlan.free,
          used: 50,
        ),
        throwsA(
          isA<QuotaExceededException>().having(
            (e) => e.code,
            'code',
            'tutor_quota_exceeded',
          ),
        ),
      );

      expect(
        PlanQuotaValidator.canRunAiGeneration(
          plan: SubscriptionPlan.free,
          used: 2,
        ),
        isTrue,
      );
      expect(
        PlanQuotaValidator.canRunAiGeneration(
          plan: SubscriptionPlan.free,
          used: 3,
        ),
        isFalse,
      );
    });

    test('QuotaUsage clamps remaining to 0 when used exceeds limit', () {
      final quota = QuotaUsage.fromJson(const {
        'used': 52,
        'limit': 50,
        'plan': 'free',
      });
      expect(quota.remaining, 0);
      expect(quota.plan, SubscriptionPlan.free);
    });
  });

  group('RAG cited_lesson_title parsing & error mapping', () {
    test('parses grounded high-confidence citation vs escalated null citation',
        () {
      final cited = TutorAnswerResult.fromJson(const {
        'message_id': 'm-101',
        'answer': 'Bind components to Semantic Tokens on an 8pt grid.',
        'cited_lesson_title':
            'Semantic Color Variables & Light/Dark Mode Tokens in Figma',
        'confidence': 'HIGH',
        'should_escalate': false,
        'matched_chunks_count': 4,
      });
      expect(cited.confidence, TutorConfidence.high);
      expect(
        cited.citedLessonTitle,
        'Semantic Color Variables & Light/Dark Mode Tokens in Figma',
      );
      expect(cited.shouldEscalate, isFalse);

      final escalated = TutorAnswerResult.fromJson(const {
        'message_id': 'm-102',
        'answer': 'Not covered in transcripts; escalated to creator.',
        'cited_lesson_title': null,
        'confidence': 'unexpected_value',
        'should_escalate': true,
        'escalation_approval_id': 'inbox-202',
        'matched_chunks_count': 0,
      });
      expect(escalated.confidence, TutorConfidence.low);
      expect(escalated.citedLessonTitle, isNull);
      expect(escalated.shouldEscalate, isTrue);
      expect(escalated.escalationApprovalId, 'inbox-202');

      final historyMsg = TutorMessage.fromJson(const {
        'id': 'tm-1',
        'course_id': 'c-1',
        'student_id': 's-1',
        'question': 'What contrast ratio is required?',
        'answer': '4.5:1 for normal body text.',
        'cited_lesson_title': 'Semantic Color Variables',
        'escalated': false,
        'created_at': '2026-12-28T12:00:00.000Z',
      });
      expect(
        TutorMessage.fromJson(historyMsg.toJson()).citedLessonTitle,
        'Semantic Color Variables',
      );
    });

    test('mapToAppException normalizes Auth, Postgrest, and Function errors', () {
      final authErr = mapToAppException(
        const AuthException('Invalid login credentials', statusCode: '400'),
      );
      expect(authErr, isA<AppAuthException>());
      expect(authErr.message, contains('Incorrect email or password'));

      final dbErr = mapToAppException(
        const PostgrestException(message: 'duplicate key value', code: '23505'),
      );
      expect(dbErr.code, '23505');

      final fn401 = mapToAppException(
        const FunctionException(status: 401, details: 'Unauthorized token'),
      );
      expect(fn401, isA<AppAuthException>());
    });
  });
}
