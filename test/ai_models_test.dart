import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/features/agents/domain/agent_models.dart';
import 'package:creator_course_studio/features/ai_studio/domain/ai_studio_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AI Edge Function response models', () {
    test('GenAiStudioResult parses draft and quota cleanly', () {
      final result = GenAiStudioResult.fromJson({
        'approval_id': 'app-1',
        'mode': 'promo_caption',
        'draft': {
          'hook': 'Scale your freelance income from Pakistan',
          'caption': 'Learn practical AI workflows.',
          'hashtags': ['#PakistanFreelancers'],
          'cta': 'Use code PKAI2026',
        },
        'quota': {'used': 2, 'limit': 3, 'plan': 'free'},
      });

      expect(result.approvalId, 'app-1');
      expect(result.mode, GenAiStudioMode.promoCaption);
      expect(result.quota?.used, 2);
      expect(result.quota?.remaining, 1);
      expect(result.quota?.plan, SubscriptionPlan.free);
    });

    test('CourseBuilderResult parses summary, takeaways, and 3 MCQs', () {
      final result = CourseBuilderResult.fromJson({
        'approval_id': 'app-2',
        'lesson_id': 'lesson-1',
        'chunks_indexed': 4,
        'draft': {
          'summary': 'Focus on a niche offer instead of bidding wars.',
          'key_takeaways': ['Pick an industry', 'Use 3 pricing tiers'],
          'questions': [
            {
              'question': 'What avoids race-to-the-bottom bidding?',
              'options': ['A', 'B', 'C', 'D'],
              'correct_index': 1,
              'explanation': 'Specialized positioning commands higher rates.',
            },
          ],
        },
        'quota': {'used': 5, 'limit': 50, 'plan': 'creator'},
      });

      expect(result.chunksIndexed, 4);
      expect(result.questions.length, 1);
      expect(result.questions.first.correctIndex, 1);
      expect(result.quota?.plan, SubscriptionPlan.creator);
    });

    test('TutorAnswerResult parses citations and escalation flags', () {
      final result = TutorAnswerResult.fromJson({
        'message_id': 'msg-1',
        'answer': 'Register with PSEB for the 0.25% IT export tax rate.',
        'cited_lesson_title': 'Receiving International USD Payments',
        'confidence': 'high',
        'should_escalate': false,
        'escalation_approval_id': null,
        'matched_chunks_count': 3,
        'quota': {'used': 12, 'limit': 50, 'plan': 'free'},
      });

      expect(result.confidence, TutorConfidence.high);
      expect(result.shouldEscalate, isFalse);
      expect(result.citedLessonTitle, 'Receiving International USD Payments');
      expect(result.matchedChunksCount, 3);
    });

    test('EngagementReportResult parses cohort stats and personalized drafts',
        () {
      final result = EngagementReportResult.fromJson({
        'approval_id': 'app-3',
        'stats': {
          'total_enrolled': 20,
          'average_completion_percent': 62,
          'inactive_count': 4,
          'struggling_count': 2,
        },
        'target_student_ids': ['stu-1', 'stu-2'],
        'draft': {
          'reminder_title': 'Keep your momentum going!',
          'reminder_body': 'Your next lesson is waiting.',
          'weekly_summary_report': '62% average completion across 20 learners.',
          'personalized_reminders': [
            {
              'student_id': 'stu-1',
              'student_name': 'Hamza Raza',
              'reason': 'inactive',
              'title': 'Ready for Lesson 2, Hamza?',
              'body': 'Pick up right where you left off.',
            },
          ],
        },
        'quota': {'used': 10, 'limit': 200, 'plan': 'pro'},
      });

      expect(result.stats.inactiveCount, 4);
      expect(result.stats.strugglingCount, 2);
      expect(result.targetStudentIds, ['stu-1', 'stu-2']);
      expect(result.personalizedReminders.single.studentName, 'Hamza Raza');
    });

    test('HTTP 429 FunctionException maps to QuotaExceededException', () {
      final mapped = mapToAppException(
        FunctionException(
          status: 429,
          details: {
            'error': 'Monthly AI generation limit reached (3/3 on free plan).',
            'code': 'ai_quota_exceeded',
          },
        ),
      );

      expect(mapped, isA<QuotaExceededException>());
      expect(mapped.code, 'ai_quota_exceeded');
      expect(mapped.message, contains('3/3'));
    });
  });
}
