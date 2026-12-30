import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/features/agents/domain/agent_models.dart';
import 'package:creator_course_studio/features/agents/domain/agents_repository.dart';
import 'package:creator_course_studio/features/agents/domain/quiz_models.dart';
import 'package:creator_course_studio/features/agents/domain/student_learning_extras_repository.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/agents/presentation/ai_service_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/student_extras_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/course_repository.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment_repository.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/lesson_progress.dart';
import 'package:creator_course_studio/features/courses/domain/module.dart';
import 'package:creator_course_studio/features/courses/presentation/courses_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StudentAuthRepo implements AuthRepository {
  int tutorQuestionsUsed = 2;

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
        tutorQuestionsUsed: tutorQuestionsUsed,
        isSuspended: false,
        createdAt: DateTime.utc(2026, 12, 1),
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

class _StudentCatalogRepo implements CourseRepository, EnrollmentRepository {
  static final Course figmaCourse = Course(
    id: 'course-figma',
    creatorId: 'creator-1',
    title: 'UI/UX & Figma Design Systems',
    description: 'Master semantic tokens & Auto Layout.',
    pricePkr: 1999,
    inviteCode: 'FIGMA26',
    isPublished: true,
    isFlagged: false,
    createdAt: DateTime.utc(2026, 12, 10),
  );

  static final Course reelsCourse = Course(
    id: 'course-reels',
    creatorId: 'creator-2',
    title: 'Short-Form Video & Reels Monetization',
    description: '3-second hooks & cohort funnels.',
    pricePkr: 0,
    inviteCode: 'REELS26',
    isPublished: true,
    isFlagged: false,
    createdAt: DateTime.utc(2026, 12, 12),
  );

  static const Lesson figmaLesson = Lesson(
    id: 'lesson-figma-1',
    moduleId: 'mod-figma-1',
    title: 'Semantic Color Variables & Light/Dark Mode Tokens',
    videoUrl: null,
    durationSeconds: 480,
    transcript:
        'Start with Primitive Palette and Semantic Tokens for instant Light and Dark Mode switching.',
    summary:
        'Bind components to Semantic Tokens backed by a Primitive Palette.',
    isPublished: true,
    orderIndex: 1,
  );

  final List<Enrollment> _enrollments = [];
  final Map<String, LessonProgress> _progress = {};

  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async {
    final normalized = inviteCode.trim().toUpperCase();
    if (normalized == 'FIGMA26') return figmaCourse;
    if (normalized == 'REELS26') return reelsCourse;
    return null;
  }

  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) async {
    final enrollment = Enrollment(
      id: 'enr-${_enrollments.length + 1}',
      courseId: course.id,
      studentId: studentId,
      amountPaidPkr: amountPaidPkr,
      enrolledAt: DateTime.utc(2026, 12, 26),
    );
    _enrollments.add(enrollment);
    return enrollment;
  }

  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async {
    return [
      for (final e in _enrollments)
        EnrolledCourseItem(
          course: e.courseId == 'course-figma' ? figmaCourse : reelsCourse,
          enrollment: e,
          totalLessons: 1,
          completedLessons:
              _progress['lesson-figma-1']?.completed == true &&
                      e.courseId == 'course-figma'
                  ? 1
                  : 0,
          progressByLessonId: Map.of(_progress),
        ),
    ];
  }

  @override
  Future<Map<String, LessonProgress>> getCourseLessonProgress({
    required String courseId,
    required String studentId,
  }) async =>
      Map.of(_progress);

  @override
  Future<LessonProgress> upsertLessonProgress({
    required String lessonId,
    required String studentId,
    required int lastPositionSeconds,
    required bool completed,
  }) async {
    final saved = LessonProgress(
      id: 'prog-$lessonId',
      lessonId: lessonId,
      studentId: studentId,
      lastPositionSeconds: lastPositionSeconds,
      completed: completed,
      updatedAt: DateTime.utc(2026, 12, 26),
    );
    _progress[lessonId] = saved;
    return saved;
  }

  @override
  Future<CourseDetail> getCourseDetail(String courseId) async {
    final course = courseId == 'course-figma' ? figmaCourse : reelsCourse;
    return CourseDetail(
      course: course,
      modules: const [
        ModuleWithLessons(
          module: Module(
            id: 'mod-figma-1',
            courseId: 'course-figma',
            title: 'Module 1: Design Tokens',
            orderIndex: 1,
          ),
          lessons: [figmaLesson],
        ),
      ],
    );
  }

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async => const [];

  @override
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<Course> updateCourse({
    required String courseId,
    String? title,
    String? description,
    int? pricePkr,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    bool? isPublished,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteCourse(String courseId) => throw UnimplementedError();

  @override
  Future<Module> createModule({
    required String courseId,
    required String title,
    required int orderIndex,
  }) =>
      throw UnimplementedError();

  @override
  Future<Module> updateModule({
    required String moduleId,
    String? title,
    int? orderIndex,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteModule(String moduleId) => throw UnimplementedError();

  @override
  Future<Lesson> createLesson({
    required String moduleId,
    required String title,
    String? videoUrl,
    int durationSeconds = 0,
    String? transcript,
    String? summary,
    bool isPublished = true,
    required int orderIndex,
  }) =>
      throw UnimplementedError();

  @override
  Future<Lesson> updateLesson({
    required String lessonId,
    String? title,
    String? videoUrl,
    bool clearVideoUrl = false,
    int? durationSeconds,
    String? transcript,
    String? summary,
    bool? isPublished,
    int? orderIndex,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteLesson(String lessonId) => throw UnimplementedError();

  @override
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) =>
      throw UnimplementedError();
}

class _StudentTutorAgentsRepo implements AgentsRepository {
  _StudentTutorAgentsRepo(this.authRepo, this.extrasRepo);
  final _StudentAuthRepo authRepo;
  final _InMemoryStudentExtrasRepo extrasRepo;

  @override
  Future<TutorAnswerResult> askTutor({
    required String courseId,
    required String question,
  }) async {
    authRepo.tutorQuestionsUsed += 1;
    const answer =
        'Use Primitive Palette and Semantic Tokens collections for one-click Light/Dark switching.';
    const cited = 'Semantic Color Variables & Light/Dark Mode Tokens';
    extrasRepo.messages.add(
      TutorMessage(
        id: 'tutor-msg-1',
        courseId: courseId,
        studentId: 'student-1',
        question: question,
        answer: answer,
        citedLessonTitle: cited,
        escalated: false,
        createdAt: DateTime.utc(2026, 12, 26),
      ),
    );
    return const TutorAnswerResult(
      messageId: 'tutor-msg-1',
      answer: answer,
      citedLessonTitle: cited,
      confidence: TutorConfidence.high,
      shouldEscalate: false,
      matchedChunksCount: 3,
    );
  }

  @override
  Future<CourseBuilderResult> runCourseBuilder({
    required String lessonId,
    String? transcript,
  }) =>
      throw UnimplementedError();

  @override
  Future<EngagementReportResult> runEngagementScan({
    required String courseId,
    int inactiveDays = 7,
  }) =>
      throw UnimplementedError();
}

class _InMemoryStudentExtrasRepo implements StudentLearningExtrasRepository {
  final List<TutorMessage> messages = [];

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
      messages
          .where((m) => m.courseId == courseId && m.studentId == studentId)
          .toList();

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
  testWidgets(
      'Student workflow: enrolls via REELS26 & FIGMA26, switches Player tabs, marks complete, and queries AI Tutor',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final authRepo = _StudentAuthRepo();
    final catalogRepo = _StudentCatalogRepo();
    final extrasRepo = _InMemoryStudentExtrasRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          courseRepositoryProvider.overrideWithValue(catalogRepo),
          enrollmentRepositoryProvider.overrideWithValue(catalogRepo),
          agentsRepositoryProvider
              .overrideWithValue(_StudentTutorAgentsRepo(authRepo, extrasRepo)),
          studentLearningExtrasRepositoryProvider.overrideWithValue(extrasRepo),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Learning'), findsOneWidget);
    expect(find.text('No enrolled courses yet'), findsOneWidget);

    // 1. Free enrollment via REELS26
    await tester.tap(find.text('Enroll by Code'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Invite code'),
      'reels26',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Short-Form Video & Reels Monetization'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Short-Form Video & Reels Monetization'),
      findsOneWidget,
    );

    // Scroll back up to Enroll by Code button for second enrollment
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();

    // 2. Paid PKR checkout enrollment via FIGMA26
    await tester.tap(find.text('Enroll by Code'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Invite code'),
      'FIGMA26',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Simulated PKR Checkout'), findsOneWidget);
    await tester.ensureVisible(find.text('Pay PKR 1999 & Enroll'));
    await tester.tap(find.text('Pay PKR 1999 & Enroll'));
    await tester.pumpAndSettle();

    // 3. Scroll down to FIGMA26 and open Course Player
    await tester.scrollUntilVisible(
      find.text('UI/UX & Figma Design Systems'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('UI/UX & Figma Design Systems'), findsOneWidget);

    await tester.tap(find.text('UI/UX & Figma Design Systems'));
    await tester.pumpAndSettle();

    expect(find.text('0% complete'), findsOneWidget);

    // Switch across Summary -> Transcript -> Quiz -> Modules tabs
    await tester.scrollUntilVisible(
      find.text('Summary'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Bind components to Semantic Tokens'),
      findsOneWidget,
    );

    await tester.tap(find.text('Transcript'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Start with Primitive Palette and Semantic Tokens',
        findRichText: true,
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Lesson Knowledge Check'), findsOneWidget);

    await tester.tap(find.text('Modules'));
    await tester.pumpAndSettle();

    // Mark lesson complete and verify progress updates to 100%
    ScaffoldMessenger.of(tester.element(find.text('Modules')))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Mark Complete'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Mark Complete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Complete'));
    await tester.pumpAndSettle();
    // Let SnackBar auto-dismiss so bottom chat send button is unobstructed
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('100% complete'), findsOneWidget);

    // 4. Open AI Tutor, ask a question, and verify cited lesson badge
    await tester.scrollUntilVisible(
      find.text('Ask AI Tutor'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ask AI Tutor'));
    await tester.pumpAndSettle();

    expect(find.text('Ask anything about this course'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(TextField)))
        .clearSnackBars();
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'Which variable collections enable Light/Dark mode?',
    );
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        'Use Primitive Palette and Semantic Tokens',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.text('Semantic Color Variables & Light/Dark Mode Tokens'),
      findsOneWidget,
    );
  });
}
