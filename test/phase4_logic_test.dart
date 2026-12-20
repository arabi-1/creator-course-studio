import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/features/agents/domain/agent_models.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/domain/quiz_models.dart';
import 'package:creator_course_studio/features/agents/domain/student_learning_extras_repository.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/agents/presentation/quiz_taker_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/student_extras_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStudentAuthRepo implements AuthRepository {
  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => 'student-1';

  @override
  Future<UserProfile?> getCurrentProfile() async => UserProfile(
        id: 'student-1',
        fullName: 'Hamza Raza',
        email: 'hamza@student.pk',
        role: UserRole.student,
        plan: SubscriptionPlan.free,
        aiGenerationsUsed: 0,
        tutorQuestionsUsed: 1,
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

class _FakeExtrasRepo implements StudentLearningExtrasRepository {
  _FakeExtrasRepo(this._quiz);

  final LessonQuiz _quiz;
  QuizAttempt? lastSubmitted;

  @override
  Future<LessonQuiz?> getPublishedLessonQuiz(String lessonId) async => _quiz;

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
  }) async {
    final attempt = QuizAttempt(
      id: 'attempt-1',
      quizId: quizId,
      studentId: studentId,
      score: score,
      total: total,
      createdAt: DateTime(2026, 12, 20),
    );
    lastSubmitted = attempt;
    return attempt;
  }
}

void main() {
  group('ApprovalStateMachine transitions', () {
    ApprovalItem makeItem(ApprovalStatus status) => ApprovalItem(
          id: 'inbox-1',
          creatorId: 'creator-1',
          courseId: 'course-1',
          lessonId: 'lesson-1',
          agentType: ApprovalAgentType.courseBuilder,
          title: 'AI Draft Summary & Quiz',
          payload: const {'summary': 'Original summary'},
          status: status,
          createdAt: DateTime.utc(2026, 12, 20),
        );

    test('allows pending -> approved and preserves edited payload', () {
      final pending = makeItem(ApprovalStatus.pending);
      final approved = ApprovalStateMachine.transition(
        item: pending,
        targetStatus: ApprovalStatus.approved,
        editedPayload: const {'summary': 'Creator edited summary'},
      );

      expect(approved.status, ApprovalStatus.approved);
      expect(approved.payload['summary'], 'Creator edited summary');
      expect(approved.isPending, isFalse);
    });

    test('allows pending -> rejected', () {
      final pending = makeItem(ApprovalStatus.pending);
      final rejected = ApprovalStateMachine.transition(
        item: pending,
        targetStatus: ApprovalStatus.rejected,
      );

      expect(rejected.status, ApprovalStatus.rejected);
    });

    test('blocks transitions from approved or rejected items', () {
      final approved = makeItem(ApprovalStatus.approved);
      final rejected = makeItem(ApprovalStatus.rejected);

      expect(
        () => ApprovalStateMachine.transition(
          item: approved,
          targetStatus: ApprovalStatus.rejected,
        ),
        throwsA(isA<AppException>()),
      );
      expect(
        () => ApprovalStateMachine.transition(
          item: rejected,
          targetStatus: ApprovalStatus.approved,
        ),
        throwsA(isA<AppException>()),
      );
      expect(
        ApprovalStateMachine.canTransition(
          from: ApprovalStatus.pending,
          to: ApprovalStatus.pending,
        ),
        isFalse,
      );
    });
  });

  group('QuizScorer evaluation logic', () {
    const sampleQuestions = [
      QuizQuestionDraft(
        question: 'Q1',
        options: ['A', 'B', 'C', 'D'],
        correctIndex: 1,
      ),
      QuizQuestionDraft(
        question: 'Q2',
        options: ['A', 'B', 'C', 'D'],
        correctIndex: 2,
      ),
      QuizQuestionDraft(
        question: 'Q3',
        options: ['A', 'B', 'C', 'D'],
        correctIndex: 0,
      ),
    ];

    test('evaluates 100% score cleanly', () {
      final result = QuizScorer.evaluate(
        questions: sampleQuestions,
        selectedOptionByQuestionIndex: const {0: 1, 1: 2, 2: 0},
      );

      expect(result.score, 3);
      expect(result.total, 3);
      expect(result.percentage, 100);
      expect(result.passed, isTrue);
      expect(result.questionCorrectness, [true, true, true]);
    });

    test('evaluates partial & failing scores with unanswered questions', () {
      final passing = QuizScorer.evaluate(
        questions: sampleQuestions,
        selectedOptionByQuestionIndex: const {0: 1, 1: 2, 2: 3},
      );
      expect(passing.score, 2);
      expect(passing.percentage, 67);
      expect(passing.passed, isTrue);

      final failing = QuizScorer.evaluate(
        questions: sampleQuestions,
        selectedOptionByQuestionIndex: const {0: 1},
      );
      expect(failing.score, 1);
      expect(failing.percentage, 33);
      expect(failing.passed, isFalse);
      expect(failing.questionCorrectness, [true, false, false]);
    });

    test('handles empty quiz without dividing by zero', () {
      final result = QuizScorer.evaluate(
        questions: const [],
        selectedOptionByQuestionIndex: const {},
      );
      expect(result.score, 0);
      expect(result.total, 0);
      expect(result.percentage, 0);
      expect(result.passed, isFalse);
    });
  });

  testWidgets('QuizTakerScreen scores answers and persists attempt',
      (WidgetTester tester) async {
    const quiz = LessonQuiz(
      id: 'quiz-1',
      lessonId: 'lesson-1',
      isPublished: true,
      questions: [
        QuizQuestionDraft(
          question: 'Which Pakistani registration lowers IT export tax to 0.25%?',
          options: ['PSEB', 'NADRA'],
          correctIndex: 0,
          explanation: 'PSEB freelancer registration qualifies for 0.25% tax.',
        ),
        QuizQuestionDraft(
          question: 'How many pricing tiers should proposals include?',
          options: ['One', 'Three'],
          correctIndex: 1,
          explanation: 'Starter, Growth, and Retainer anchor value.',
        ),
      ],
    );

    final fakeExtras = _FakeExtrasRepo(quiz);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeStudentAuthRepo()),
          studentLearningExtrasRepositoryProvider.overrideWithValue(fakeExtras),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const QuizTakerScreen(lessonId: 'lesson-1'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('PSEB'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Three'));
    await tester.tap(find.text('Three'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Submit Quiz'));
    await tester.tap(find.text('Submit Quiz'));
    await tester.pumpAndSettle();

    expect(find.text('2 / 2 (100%)'), findsOneWidget);
    expect(find.text('Retry Quiz'), findsOneWidget);
    expect(fakeExtras.lastSubmitted?.score, 2);
    expect(fakeExtras.lastSubmitted?.total, 2);
  });
}
