import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/features/agents/domain/approval_inbox_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/domain/quiz_models.dart';
import 'package:creator_course_studio/features/agents/domain/student_learning_extras_repository.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/quiz_taker_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/student_extras_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCreatorAuthRepo implements AuthRepository {
  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => 'creator-1';

  @override
  Future<UserProfile?> getCurrentProfile() async => UserProfile(
        id: 'creator-1',
        fullName: 'Zainab Tariq',
        email: 'zainab@creatorstudio.pk',
        role: UserRole.creator,
        plan: SubscriptionPlan.creator,
        aiGenerationsUsed: 2,
        tutorQuestionsUsed: 0,
        isSuspended: false,
        createdAt: DateTime(2026, 1, 1),
      );

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _FakeApprovalInboxRepo implements ApprovalInboxRepository {
  _FakeApprovalInboxRepo({
    List<ApprovalItem>? items,
    this.throwOnLoad = false,
  }) : _items = List<ApprovalItem>.from(items ?? const []);

  final List<ApprovalItem> _items;
  final bool throwOnLoad;
  Map<String, dynamic>? lastApprovedPayload;

  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async {
    if (throwOnLoad) {
      throw const AppException('Network unavailable while loading inbox.');
    }
    return List.of(_items);
  }

  @override
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) async {
    lastApprovedPayload = editedPayload;
    final updated = ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.approved,
      editedPayload: editedPayload,
    );
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) _items[idx] = updated;
    return updated;
  }

  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) async {
    final updated = ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.rejected,
    );
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) _items[idx] = updated;
    return updated;
  }
}

class _EmptyQuizExtrasRepo implements StudentLearningExtrasRepository {
  @override
  Future<LessonQuiz?> getPublishedLessonQuiz(String lessonId) async => null;

  @override
  Future<List<QuizAttempt>> getStudentQuizAttempts({
    required String quizId,
    required String studentId,
  }) async =>
      const [];

  @override
  Future<List<TutorMessage>> getTutorMessages({
    required String courseId,
    required String studentId,
  }) async =>
      const [];

  @override
  Future<QuizAttempt> submitQuizAttempt({
    required String quizId,
    required String studentId,
    required int score,
    required int total,
  }) =>
      throw UnimplementedError();
}

void main() {
  testWidgets('ApprovalInboxScreen review, edit, and approve flow works end-to-end',
      (WidgetTester tester) async {
    final pendingDraft = ApprovalItem(
      id: 'inbox-1',
      creatorId: 'creator-1',
      courseId: 'course-1',
      lessonId: 'lesson-1',
      agentType: ApprovalAgentType.courseBuilder,
      title: 'AI Draft: Summary & Quiz for Lesson 1',
      payload: const {
        'summary': 'Initial AI summary text.',
        'questions': [
          {
            'question': 'What is Step 1?',
            'options': ['A', 'B', 'C', 'D'],
            'correct_index': 0,
          },
        ],
      },
      status: ApprovalStatus.pending,
      createdAt: DateTime.utc(2026, 12, 20),
    );

    final fakeRepo = _FakeApprovalInboxRepo(items: [pendingDraft]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeCreatorAuthRepo()),
          approvalInboxRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ApprovalInboxScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pending (1)'), findsOneWidget);
    expect(find.text('AI Draft: Summary & Quiz for Lesson 1'), findsOneWidget);

    // Open review sheet
    await tester.tap(find.text('AI Draft: Summary & Quiz for Lesson 1'));
    await tester.pumpAndSettle();

    expect(find.text('Approve & Publish'), findsOneWidget);

    // Edit summary text before approving
    final summaryField = find.widgetWithText(
      TextFormField,
      'Initial AI summary text.',
    );
    await tester.enterText(summaryField, 'Polished summary by Zainab.');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Approve & Publish'));
    await tester.tap(find.text('Approve & Publish'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastApprovedPayload?['summary'], 'Polished summary by Zainab.');
    expect(find.text('Pending (0)'), findsOneWidget);
    expect(find.text('No pending drafts'), findsOneWidget);

    // Switch to Approved tab and verify item appears
    await tester.tap(find.text('Approved'));
    await tester.pumpAndSettle();
    expect(find.text('AI Draft: Summary & Quiz for Lesson 1'), findsOneWidget);
  });

  testWidgets('ApprovalInboxScreen renders empty state when no drafts exist',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeCreatorAuthRepo()),
          approvalInboxRepositoryProvider
              .overrideWithValue(_FakeApprovalInboxRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ApprovalInboxScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('No pending drafts'), findsOneWidget);
  });

  testWidgets('ApprovalInboxScreen renders error state with Retry button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeCreatorAuthRepo()),
          approvalInboxRepositoryProvider.overrideWithValue(
            _FakeApprovalInboxRepo(throwOnLoad: true),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ApprovalInboxScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(
      find.text('Network unavailable while loading inbox.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('QuizTakerScreen shows clean empty state when no quiz is published',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeCreatorAuthRepo()),
          studentLearningExtrasRepositoryProvider
              .overrideWithValue(_EmptyQuizExtrasRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const QuizTakerScreen(lessonId: 'lesson-without-quiz'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('No published quiz yet'), findsOneWidget);
  });
}
