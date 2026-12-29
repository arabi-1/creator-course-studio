import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/dashboard/domain/dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApprovalItem model & enums', () {
    test('parses all agent types, status fallbacks, and nullable lesson_id', () {
      expect(
        ApprovalAgentType.fromString('course_builder'),
        ApprovalAgentType.courseBuilder,
      );
      expect(
        ApprovalAgentType.fromString('TUTOR_ESCALATION'),
        ApprovalAgentType.tutorEscalation,
      );
      expect(
        ApprovalAgentType.fromString('engagement'),
        ApprovalAgentType.engagement,
      );
      expect(
        ApprovalAgentType.fromString('unknown_agent'),
        ApprovalAgentType.genaiStudio,
      );

      expect(ApprovalStatus.fromString('APPROVED'), ApprovalStatus.approved);
      expect(ApprovalStatus.fromString('rejected'), ApprovalStatus.rejected);
      expect(ApprovalStatus.fromString('unexpected'), ApprovalStatus.pending);

      final item = ApprovalItem.fromJson(const {
        'id': 'app-99',
        'creator_id': 'creator-1',
        'course_id': 'course-1',
        'lesson_id': null,
        'agent_type': 'engagement',
        'title': 'Weekly Nudge Draft',
        'payload': {'reminder_title': 'Keep learning!'},
        'status': 'pending',
        'created_at': '2026-12-28T08:00:00.000Z',
      });

      expect(item.isPending, isTrue);
      expect(item.lessonId, isNull);
      expect(item.payload['reminder_title'], 'Keep learning!');

      final serialized = item.toJson();
      final roundTrip = ApprovalItem.fromJson(serialized);
      expect(roundTrip.id, item.id);
      expect(roundTrip.agentType, ApprovalAgentType.engagement);
      expect(roundTrip.status, ApprovalStatus.pending);
    });
  });

  group('AppNotification & CreatorAnalytics models', () {
    test('AppNotification parses defaults and toggles isRead via copyWith', () {
      final notification = AppNotification.fromJson(const {
        'id': 'notif-1',
        'user_id': 'student-1',
        'title': 'Welcome to FIGMA26',
        'body': 'Module 1 is unlocked.',
        'is_read': false,
        'created_at': '2026-12-28T09:00:00.000Z',
      });

      expect(notification.isRead, isFalse);
      final read = notification.copyWith(isRead: true);
      expect(read.isRead, isTrue);
      expect(read.title, 'Welcome to FIGMA26');

      expect(CreatorAnalytics.empty.totalEnrollments, 0);
      expect(CreatorAnalytics.empty.totalRevenuePkr, 0);
      expect(CreatorAnalytics.empty.pendingInboxCount, 0);
    });
  });

  group('UserProfile, UserRole & SubscriptionPlan', () {
    test('UserProfile displayName falls back to email prefix when name is blank',
        () {
      final blankNameProfile = UserProfile.fromJson(const {
        'id': 'u-1',
        'full_name': '   ',
        'email': 'ayesha@student.pk',
        'role': 'student',
        'plan': 'free',
        'ai_generations_used': 0,
        'tutor_questions_used': 2,
        'is_suspended': false,
        'created_at': '2026-12-28T10:00:00.000Z',
      });

      expect(blankNameProfile.displayName, 'ayesha');
      expect(
        UserProfile.fromJson(blankNameProfile.toJson()),
        equals(blankNameProfile),
      );

      final named = blankNameProfile.copyWith(fullName: 'Ayesha Siddiqui');
      expect(named.displayName, 'Ayesha Siddiqui');
    });

    test('UserRole and SubscriptionPlan enforce safe fallbacks and home routes',
        () {
      expect(UserRole.fromString('CREATOR'), UserRole.creator);
      expect(UserRole.fromString('admin'), UserRole.admin);
      expect(UserRole.fromString('super_root'), UserRole.student);

      expect(UserRole.creator.homeRoute, AppRoutes.creatorDashboard);
      expect(UserRole.student.homeRoute, AppRoutes.studentDashboard);
      expect(UserRole.admin.homeRoute, AppRoutes.adminDashboard);
      expect(UserRole.signUpRoles, isNot(contains(UserRole.admin)));

      expect(SubscriptionPlan.fromString('PRO'), SubscriptionPlan.pro);
      expect(SubscriptionPlan.fromString('creator'), SubscriptionPlan.creator);
      expect(SubscriptionPlan.fromString('enterprise'), SubscriptionPlan.free);
    });
  });
}
