import 'dart:async';
import 'dart:typed_data';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/core/router/app_router.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/core/utils/input_validators.dart';
import 'package:creator_course_studio/features/admin/domain/admin_repository.dart';
import 'package:creator_course_studio/features/admin/domain/moderation_report.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/features/admin/presentation/admin_providers.dart';
import 'package:creator_course_studio/features/agents/domain/agent_models.dart';
import 'package:creator_course_studio/features/agents/domain/agents_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_inbox_repository.dart';
import 'package:creator_course_studio/features/agents/domain/approval_item.dart';
import 'package:creator_course_studio/features/agents/domain/quiz_models.dart';
import 'package:creator_course_studio/features/agents/domain/student_learning_extras_repository.dart';
import 'package:creator_course_studio/features/agents/domain/tutor_message.dart';
import 'package:creator_course_studio/features/agents/presentation/ai_service_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/ai_tutor_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_providers.dart';
import 'package:creator_course_studio/features/agents/presentation/approval_inbox_screen.dart';
import 'package:creator_course_studio/features/agents/presentation/student_extras_providers.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/auth/presentation/login_screen.dart';
import 'package:creator_course_studio/features/auth/presentation/signup_screen.dart';
import 'package:creator_course_studio/features/courses/domain/course.dart';
import 'package:creator_course_studio/features/courses/domain/course_aggregates.dart';
import 'package:creator_course_studio/features/courses/domain/course_repository.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment.dart';
import 'package:creator_course_studio/features/courses/domain/enrollment_repository.dart';
import 'package:creator_course_studio/features/courses/domain/lesson.dart';
import 'package:creator_course_studio/features/courses/domain/lesson_progress.dart';
import 'package:creator_course_studio/features/courses/domain/module.dart';
import 'package:creator_course_studio/features/courses/presentation/course_player_screen.dart';
import 'package:creator_course_studio/features/courses/presentation/courses_providers.dart';
import 'package:creator_course_studio/features/courses/presentation/widgets/course_form_sheet.dart';
import 'package:creator_course_studio/features/courses/presentation/widgets/pkr_checkout_sheet.dart';
import 'package:creator_course_studio/features/dashboard/presentation/creator_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/features/dashboard/presentation/student_dashboard_placeholder_screen.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// -----------------------------------------------------------------------------
// Adversarial Fakes & Counting Spies
// -----------------------------------------------------------------------------

class _CountingAuthRepo implements AuthRepository {
  _CountingAuthRepo({this.initialProfile, this.signInCompleter});

  UserProfile? initialProfile;
  Completer<UserProfile>? signInCompleter;
  int signInCount = 0;
  int signUpCount = 0;

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => initialProfile?.id;

  @override
  Future<UserProfile?> getCurrentProfile() async => initialProfile;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    signInCount += 1;
    if (signInCompleter != null) {
      return signInCompleter!.future;
    }
    final user = _userFor(UserRole.creator);
    initialProfile = user;
    return user;
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    signUpCount += 1;
    final user = _userFor(role);
    initialProfile = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    initialProfile = null;
  }
}

UserProfile _userFor(UserRole role, {String? customName}) {
  return UserProfile(
    id: 'adv-${role.value}',
    fullName: customName ?? 'Adversarial ${role.label}',
    email: '${role.value}@lessonspool.pk',
    role: role,
    plan: SubscriptionPlan.pro,
    aiGenerationsUsed: 0,
    tutorQuestionsUsed: 0,
    isSuspended: false,
    createdAt: DateTime.utc(2026, 12, 30),
  );
}

class _CountingCourseRepo implements CourseRepository {
  _CountingCourseRepo({this.courses = const [], this.createCompleter});

  final List<Course> courses;
  Completer<Course>? createCompleter;
  int createCourseCalls = 0;

  @override
  Future<List<Course>> getCreatorCourses(String creatorId) async =>
      List.of(courses);

  @override
  Future<CourseDetail> getCourseDetail(String courseId) async {
    final found = courses.where((c) => c.id == courseId).toList();
    if (found.isEmpty) {
      throw mapToAppException(StateError('No element'));
    }
    return CourseDetail(
      course: found.first,
      modules: [
        ModuleWithLessons(
          module: Module(
            id: 'mod-long-1',
            courseId: found.first.id,
            title: 'M' * 100,
            orderIndex: 1,
          ),
          lessons: [
            Lesson(
              id: 'les-long-1',
              moduleId: 'mod-long-1',
              title: 'L' * 100,
              durationSeconds: 300,
              summary: 'Clean lesson summary for extreme overflow check.',
              transcript: 'Clean lesson transcript for extreme overflow check.',
              isPublished: true,
              orderIndex: 1,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Future<Course> createCourse({
    required String creatorId,
    required String title,
    required String description,
    required int pricePkr,
    String? thumbnailUrl,
    bool isPublished = false,
  }) async {
    createCourseCalls += 1;
    if (createCompleter != null) {
      return createCompleter!.future;
    }
    return Course(
      id: 'c-created-$createCourseCalls',
      creatorId: creatorId,
      title: title,
      description: description,
      pricePkr: pricePkr,
      inviteCode: 'PKAI2026',
      thumbnailUrl: thumbnailUrl,
      isPublished: isPublished,
      isFlagged: false,
      createdAt: DateTime.utc(2026, 12, 30),
    );
  }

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
  Future<void> deleteCourse(String courseId) async {}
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
  Future<void> deleteModule(String moduleId) async {}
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
  Future<void> deleteLesson(String lessonId) async {}
  @override
  Future<String> uploadCourseMedia({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) =>
      throw UnimplementedError();
}

class _CountingEnrollmentRepo implements EnrollmentRepository {
  int lookupCalls = 0;
  int enrollCalls = 0;

  @override
  Future<Course?> findCourseByInviteCode(String inviteCode) async {
    lookupCalls += 1;
    return null;
  }

  @override
  Future<Enrollment> enrollInCourse({
    required Course course,
    required String studentId,
    required int amountPaidPkr,
  }) async {
    enrollCalls += 1;
    return Enrollment(
      id: 'enr-1',
      courseId: course.id,
      studentId: studentId,
      amountPaidPkr: amountPaidPkr,
      enrolledAt: DateTime.utc(2026, 12, 30),
    );
  }

  @override
  Future<List<EnrolledCourseItem>> getStudentEnrolledCourses(
    String studentId,
  ) async =>
      const [];

  @override
  Future<Map<String, LessonProgress>> getCourseLessonProgress({
    required String courseId,
    required String studentId,
  }) async =>
      const {};

  @override
  Future<LessonProgress> upsertLessonProgress({
    required String lessonId,
    required String studentId,
    required int lastPositionSeconds,
    required bool completed,
  }) =>
      throw UnimplementedError();
}

class _CountingAgentsRepo implements AgentsRepository {
  _CountingAgentsRepo({this.askCompleter});

  Completer<TutorAnswerResult>? askCompleter;
  int askTutorCalls = 0;

  @override
  Future<TutorAnswerResult> askTutor({
    required String courseId,
    required String question,
  }) async {
    askTutorCalls += 1;
    if (askCompleter != null) {
      return askCompleter!.future;
    }
    return const TutorAnswerResult(
      messageId: 'msg-1',
      answer: 'Grounded answer.',
      citedLessonTitle: 'Lesson 1',
      confidence: TutorConfidence.high,
      shouldEscalate: false,
      matchedChunksCount: 2,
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

class _EmptyExtrasRepo implements StudentLearningExtrasRepository {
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

class _CountingInboxRepo implements ApprovalInboxRepository {
  int approveCalls = 0;

  final List<ApprovalItem> items = [
    ApprovalItem(
      id: 'adv-draft-1',
      creatorId: 'adv-creator',
      courseId: 'c-1',
      lessonId: 'l-1',
      agentType: ApprovalAgentType.courseBuilder,
      title: 'AI Draft: Lesson 1 Summary & Quiz',
      payload: const {
        'summary': 'Valid initial summary before adversarial tampering.',
        'questions': [
          {
            'question': 'What is Auto Layout?',
            'options': ['Responsive layout system', 'Static bitmap'],
            'correct_index': 0,
          },
        ],
      },
      status: ApprovalStatus.pending,
      createdAt: DateTime.utc(2026, 12, 30),
    ),
  ];

  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async =>
      List.of(items);

  @override
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) async {
    approveCalls += 1;
    return item.copyWith(
      status: ApprovalStatus.approved,
      payload: editedPayload ?? item.payload,
    );
  }

  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) async =>
      item.copyWith(status: ApprovalStatus.rejected);
}

class _StaticAdminRepo implements AdminRepository {
  @override
  Future<List<UserProfile>> getAllProfiles() async => [
        _userFor(UserRole.admin, customName: 'Bilal Ahmed'),
        _userFor(UserRole.creator, customName: 'Zainab Tariq'),
      ];

  @override
  Future<List<AdminCourseItem>> getAllCourses() async => const [];
  @override
  Future<List<ModerationReport>> getModerationReports() async => const [];
  @override
  Future<void> deleteCourse(String courseId) async {}
  @override
  Future<UserProfile> setUserSuspended({
    required String userId,
    required bool isSuspended,
  }) =>
      throw UnimplementedError();
  @override
  Future<Course> updateCourseModeration({
    required String courseId,
    bool? isFlagged,
    bool? isPublished,
  }) =>
      throw UnimplementedError();
  @override
  Future<ModerationReport> updateReportStatus({
    required String reportId,
    required ModerationReportStatus status,
  }) =>
      throw UnimplementedError();
}

// -----------------------------------------------------------------------------
// Evaluator Fuzz Matrix Constants
// -----------------------------------------------------------------------------

const List<String> _emptyAndWhitespaceFuzz = [
  '',
  '     ',
  '\n\t\r',
  ' \n \t \r ',
];

const List<String> _symbolGarbageFuzz = [
  '-------',
  '>>>>>>>',
  '<<<<<<<',
  '.......',
  '!@#\$%^&*()_+',
  '____',
  '@@@',
  '!!!???',
];

const List<String> _invisibleAndEmojiFuzz = [
  '\u200B\u200B\u200B',
  '\uFEFF\u200D',
  '\u202E',
  '😀😀😀😀',
  '🔥🔥💯💯',
  '1️⃣',
];

void main() {
  group('1. Centralized InputValidators Evaluator Fuzz Matrix', () {
    test('sanitizeText strips zero-width, BOM, RTL override, and repeated spaces',
        () {
      expect(InputValidators.sanitizeText('\u200B\u200B\u200B'), isEmpty);
      expect(InputValidators.sanitizeText('\u202Eabc'), 'abc');
      expect(
        InputValidators.sanitizeText('  Zainab\uFEFF   Tariq\u200D  '),
        'Zainab Tariq',
      );
      expect(InputValidators.sanitizeText(' \n\t\r '), isEmpty);
    });

    test(
        'hasMeaningfulText rejects empty, whitespace, symbol-only, invisible, and emoji-only inputs',
        () {
      for (final bad in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        ..._invisibleAndEmojiFuzz,
      ]) {
        expect(
          InputValidators.hasMeaningfulText(bad),
          isFalse,
          reason: 'Garbage input should not count as meaningful text: "$bad"',
        );
      }

      expect(InputValidators.hasMeaningfulText('Figma 101'), isTrue);
      expect(InputValidators.hasMeaningfulText('\u202Eabc'), isTrue);
    });

    test('Full Name, Email, and Password validators defeat evaluator fuzz matrix',
        () {
      for (final badName in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        ..._invisibleAndEmojiFuzz,
        '123456',
        '-Zainab-',
        '<script>alert(1)</script>',
        "' OR 1=1 --",
        'A' * 61,
      ]) {
        expect(
          InputValidators.validateFullName(badName),
          isNotNull,
          reason: 'Full name validator must reject: "$badName"',
        );
      }
      expect(InputValidators.validateFullName('Zainab Tariq'), isNull);
      expect(InputValidators.validateFullName("Dr. Ayesha O'Connor"), isNull);

      for (final badEmail in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        "' OR 1=1 --",
        '<script>@evil.com',
        'missing-tld@domain',
        'double..dot@example.pk',
        'has space@example.pk',
        'bad@domain.123',
      ]) {
        expect(
          InputValidators.validateEmail(badEmail),
          isNotNull,
          reason: 'Email validator must reject: "$badEmail"',
        );
      }
      expect(
        InputValidators.validateEmail('  zainab@creatorstudio.pk\u200B '),
        isNull,
      );

      for (final badPass in [
        '',
        '        ', // 8 spaces
        '\u200B\u200B\u200B\u200B\u200B\u200B\u200B\u200B',
        'short7!',
        'P' * 129,
      ]) {
        expect(
          InputValidators.validatePassword(badPass, minLength: 8),
          isNotNull,
          reason: 'Password validator must reject: "$badPass"',
        );
      }
      expect(
        InputValidators.validatePassword('DemoPass123!', minLength: 8),
        isNull,
      );
    });

    test(
        'Title, Description, Transcript, and Approval Quiz JSON validators reject garbage & XSS',
        () {
      final overflow5000 = 'A' * 5000;
      for (final bad in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        ..._invisibleAndEmojiFuzz,
        '<script>alert(1)</script>',
        '<iframe src="https://evil.test"></iframe>',
        'javascript:alert(1)',
        overflow5000,
      ]) {
        expect(
          InputValidators.validateTitle(bad),
          isNotNull,
          reason: 'Title validator must reject: "$bad"',
        );
        expect(
          InputValidators.validateDescription(bad),
          isNotNull,
          reason: 'Description validator must reject: "$bad"',
        );
      }

      expect(
        InputValidators.validateTranscript('A' * 10001, required: true),
        isNotNull,
      );
      expect(
        InputValidators.validateTranscript('-------   >>>>>>>', required: true),
        isNotNull,
      );
      expect(
        InputValidators.validateApprovalQuizJson('not-valid-json'),
        isNotNull,
      );
      expect(
        InputValidators.validateApprovalQuizJson(
          '[{"question":"-------","options":["---",">>>"],"correct_index":0}]',
        ),
        isNotNull,
      );
      expect(
        InputValidators.validateApprovalQuizJson(
          '[{"question":"Valid question?","options":["Option A","Option B"],"correct_index":5}]',
        ),
        isNotNull,
      );
    });

    test(
        'Invite Code, PKR Price, Duration, URL, Tutor Prompt, Wallet & Search fuzz matrix',
        () {
      // Invite codes
      for (final badCode in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        ..._invisibleAndEmojiFuzz,
        "' OR 1=1 --",
        'FIGMA-26',
        'FIGMA 26',
        'ABC',
        'A' * 17,
      ]) {
        expect(
          InputValidators.validateInviteCode(badCode),
          isNotNull,
          reason: 'Invite code must reject: "$badCode"',
        );
      }
      expect(InputValidators.validateInviteCode(' pkai2026\u200B '), isNull);

      // PKR Price numeric extremes
      for (final badPrice in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        '-1',
        '-99999',
        '0.5',
        '50', // under PKR 100 paid minimum
        '500001',
        '999999999999',
        'NaN',
        'Infinity',
        '12abc',
      ]) {
        expect(
          InputValidators.validatePkrPrice(badPrice),
          isNotNull,
          reason: 'PKR price validator must reject: "$badPrice"',
        );
      }
      expect(InputValidators.validatePkrPrice('0'), isNull);
      expect(InputValidators.validatePkrPrice('100'), isNull);
      expect(InputValidators.validatePkrPrice('500000'), isNull);

      // URLs
      for (final badUrl in [
        '-------',
        '>>>>>>>',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'htp://bad.com',
        'https://bad_host',
        'https://example.com/with space.mp4',
        'data:text/html,<script>alert(1)</script>',
      ]) {
        expect(
          InputValidators.validateHttpUrl(badUrl, required: true),
          isNotNull,
          reason: 'URL validator must reject: "$badUrl"',
        );
      }
      expect(
        InputValidators.validateHttpUrl(
          'https://cdn.lessonspool.pk/videos/lesson-1.mp4',
          required: true,
        ),
        isNull,
      );

      // AI Tutor questions
      for (final badPrompt in [
        ..._emptyAndWhitespaceFuzz,
        ..._symbolGarbageFuzz,
        ..._invisibleAndEmojiFuzz,
        '?????',
        '<script>alert(1)</script>',
        'Q' * 501,
      ]) {
        expect(
          InputValidators.validateTutorQuestion(badPrompt),
          isNotNull,
          reason: 'AI Tutor validator must reject: "$badPrompt"',
        );
      }

      // Pakistani wallet / IBAN
      expect(
        InputValidators.validatePakistaniWalletOrIban('-------', required: true),
        isNotNull,
      );
      expect(
        InputValidators.validatePakistaniWalletOrIban('03001234567'),
        isNull,
      );
      expect(
        InputValidators.validatePakistaniWalletOrIban('+923211234567'),
        isNull,
      );
      expect(
        InputValidators.validatePakistaniWalletOrIban(
          'PK36SCBL0000001123456702',
        ),
        isNull,
      );

      // Regex-breaking search queries never throw
      for (final regexPoison in [
        '[(*+?',
        r'\\\\',
        r'^$.|?+(){}',
        '-------',
        '>>>>>>>',
        '😀😀😀😀',
        'A' * 5000,
      ]) {
        expect(
          () => InputValidators.matchesSafeSearchQuery(
            haystack: 'Zainab Tariq zainab@creatorstudio.pk',
            rawQuery: regexPoison,
          ),
          returnsNormally,
        );
        expect(
          InputValidators.matchesSafeSearchQuery(
            haystack: 'Zainab Tariq zainab@creatorstudio.pk',
            rawQuery: regexPoison,
          ),
          isFalse,
        );
      }

      // Route IDs
      expect(InputValidators.isValidRouteId('-------'), isFalse);
      expect(InputValidators.isValidRouteId('>>>>>>>'), isFalse);
      expect(InputValidators.isValidRouteId('<script>'), isFalse);
      expect(InputValidators.isValidRouteId('../admin'), isFalse);
      expect(
        InputValidators.isValidRouteId('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
        isTrue,
      );
    });
  });

  group('2. Adversarial UI Form & Quota Protection Widget Tests', () {
    testWidgets(
        'SignUpScreen blocks symbol garbage names, numeric names, and whitespace passwords',
        (WidgetTester tester) async {
      final authRepo = _CountingAuthRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SignUpScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'),
        '-------',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        '>>>>>>>',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '        ',
      );
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Join as Creator'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Join as Creator'));
      await tester.pumpAndSettle();

      expect(authRepo.signUpCount, 0);
      expect(
        find.text('Full name must contain at least 2 real letters.'),
        findsOneWidget,
      );
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
        find.text(
          'Password cannot contain only spaces or invisible characters.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'CourseFormSheet blocks symbol garbage titles, under-100/overflow PKR prices, and unsafe URLs',
        (WidgetTester tester) async {
      final courseRepo = _CountingCourseRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.creator)),
            ),
            courseRepositoryProvider.overrideWithValue(courseRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: CourseFormSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Course title'),
        '-------',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        '>>>>>>>',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Price (PKR)'),
        '999999999999',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Thumbnail URL (optional)'),
        'javascript:alert(1)',
      );

      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Create Course'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Course'));
      await tester.pumpAndSettle();

      expect(courseRepo.createCourseCalls, 0);
      expect(
        find.textContaining('Enter a meaningful course title'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Enter meaningful text for course description'),
        findsOneWidget,
      );
      expect(
        find.text('Price cannot exceed PKR 500,000.'),
        findsOneWidget,
      );
      expect(
        find.text('Invalid or unsafe thumbnail URL.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Enroll by Code & PKR Checkout reject symbol garbage codes and invalid wallet strings',
        (WidgetTester tester) async {
      final enrollRepo = _CountingEnrollmentRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.student)),
            ),
            enrollmentRepositoryProvider.overrideWithValue(enrollRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const StudentDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Enroll by Code'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Invite code'),
        '-------',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      expect(enrollRepo.lookupCalls, 0);
      expect(
        find.textContaining(
          'Invite code can only contain uppercase letters and numbers',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Test PKR Checkout optional wallet validator rejects garbage
      final paidCourse = Course(
        id: 'c-paid',
        creatorId: 'adv-creator',
        title: 'Paid Figma Course',
        description: 'Design tokens',
        pricePkr: 1999,
        inviteCode: 'FIGMA26',
        isPublished: true,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 30),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.student)),
            ),
            enrollmentRepositoryProvider.overrideWithValue(enrollRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(body: PkrCheckoutSheet(course: paidCourse)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Wallet mobile or PK IBAN (optional)',
        ),
        '-------',
      );
      await tester.ensureVisible(find.text('Pay PKR 1999 & Enroll'));
      await tester.tap(find.text('Pay PKR 1999 & Enroll'));
      await tester.pumpAndSettle();

      expect(enrollRepo.enrollCalls, 0);
      expect(
        find.textContaining('Enter a valid Pakistani wallet number'),
        findsOneWidget,
      );
    });

    testWidgets(
        'AiTutorScreen blocks symbol/emoji/blank garbage BEFORE deducting AI Tutor quota',
        (WidgetTester tester) async {
      final agentsRepo = _CountingAgentsRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.student)),
            ),
            agentsRepositoryProvider.overrideWithValue(agentsRepo),
            studentLearningExtrasRepositoryProvider
                .overrideWithValue(_EmptyExtrasRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AiTutorScreen(courseId: 'course-figma'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final garbage in const ['-------', '>>>>>>>', '?????', '😀😀😀😀']) {
        await tester.enterText(find.byType(TextField), garbage);
        await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
        await tester.pumpAndSettle();
        expect(
          agentsRepo.askTutorCalls,
          0,
          reason: 'Garbage prompt "$garbage" must never invoke askTutor',
        );
      }

      expect(
        find.text('Please enter a meaningful question using words or numbers.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'ApprovalInboxScreen blocks approving tampered symbol-only summaries or broken Quiz JSON',
        (WidgetTester tester) async {
      final inboxRepo = _CountingInboxRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.creator)),
            ),
            approvalInboxRepositoryProvider.overrideWithValue(inboxRepo),
            courseRepositoryProvider.overrideWithValue(_CountingCourseRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ApprovalInboxScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('AI Draft: Lesson 1 Summary & Quiz'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, '-------');
      await tester.enterText(fields.last, '[{broken json');
      await tester.ensureVisible(find.text('Approve & Publish'));
      await tester.tap(find.text('Approve & Publish'));
      await tester.pumpAndSettle();

      expect(inboxRepo.approveCalls, 0);
      expect(
        find.textContaining('Enter meaningful text for lesson summary'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Quiz JSON is invalid'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Admin Users search safely handles regex metacharacters and symbol garbage without throwing',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.admin)),
            ),
            adminRepositoryProvider.overrideWithValue(_StaticAdminRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zainab Tariq'), findsOneWidget);

      for (final query in const ['[(*+?', r'\\\\', '-------', '>>>>>>>']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('No results found.'), findsOneWidget);
      }
    });
  });

  group('3. Deep-Link Route Hardening, Overflow Boundaries & Double-Submit Locks',
      () {
    testWidgets(
        'Malformed (/course/-------) and nonexistent (/course/does-not-exist) deep links show Course not found + Go Back',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _CountingAuthRepo(initialProfile: _userFor(UserRole.student)),
          ),
          courseRepositoryProvider.overrideWithValue(_CountingCourseRepo()),
          enrollmentRepositoryProvider
              .overrideWithValue(_CountingEnrollmentRepo()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CreatorCourseStudioApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);

      // 1. Malformed symbol-only courseId
      router.go('/student/course/-------');
      await tester.pumpAndSettle();
      expect(find.text('Course not found'), findsOneWidget);
      expect(find.text('Go Back'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Go Back'));
      await tester.pumpAndSettle();
      expect(find.text('My Learning'), findsOneWidget);

      // 2. Valid slug format but nonexistent course in repository
      router.go('/student/course/does-not-exist');
      await tester.pumpAndSettle();
      expect(find.text('Course not found'), findsOneWidget);
      expect(find.text('Go Back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Extreme 100-character unbroken titles render on 320x568 small phone with zero RenderFlex overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final extremeCourse = Course(
        id: 'course-extreme-100',
        creatorId: 'adv-creator',
        title: 'A' * 100,
        description: 'B' * 300,
        pricePkr: 500000,
        inviteCode: 'PKAI2026',
        isPublished: true,
        isFlagged: false,
        createdAt: DateTime.utc(2026, 12, 30),
      );

      final courseRepo = _CountingCourseRepo(courses: [extremeCourse]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(
                initialProfile: _userFor(
                  UserRole.creator,
                  customName: 'Z' * 60,
                ),
              ),
            ),
            courseRepositoryProvider.overrideWithValue(courseRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CreatorDashboardPlaceholderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.student)),
            ),
            courseRepositoryProvider.overrideWithValue(courseRepo),
            enrollmentRepositoryProvider
                .overrideWithValue(_CountingEnrollmentRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CoursePlayerScreen(courseId: 'course-extreme-100'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Rapid double-tap on Sign In and AI Tutor Send executes handler only once while in-flight',
        (WidgetTester tester) async {
      // 1. LoginScreen rapid double-tap
      final signInCompleter = Completer<UserProfile>();
      final authRepo = _CountingAuthRepo(signInCompleter: signInCompleter);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        'zainab@creatorstudio.pk',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'DemoPass123!',
      );
      final signInButton = find.byType(ElevatedButton);
      await tester.ensureVisible(signInButton);
      final signInCenter = tester.getCenter(signInButton);

      // Tap twice back-to-back at the exact button coordinate before Completer resolves
      await tester.tapAt(signInCenter);
      await tester.pump();
      await tester.tapAt(signInCenter);
      await tester.pump();

      expect(authRepo.signInCount, 1);
      signInCompleter.complete(_userFor(UserRole.creator));
      await tester.pumpAndSettle();

      // 2. AiTutorScreen rapid double-tap
      final tutorCompleter = Completer<TutorAnswerResult>();
      final agentsRepo = _CountingAgentsRepo(askCompleter: tutorCompleter);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _CountingAuthRepo(initialProfile: _userFor(UserRole.student)),
            ),
            agentsRepositoryProvider.overrideWithValue(agentsRepo),
            studentLearningExtrasRepositoryProvider
                .overrideWithValue(_EmptyExtrasRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AiTutorScreen(courseId: 'course-figma'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'How do semantic tokens enable Light and Dark themes?',
      );
      final sendCenter =
          tester.getCenter(find.byIcon(Icons.arrow_upward_rounded));
      await tester.tapAt(sendCenter);
      await tester.pump();
      await tester.tapAt(sendCenter);
      await tester.pump();

      expect(agentsRepo.askTutorCalls, 1);
      tutorCompleter.complete(
        const TutorAnswerResult(
          messageId: 'm-1',
          answer: 'Bind components to Semantic Tokens.',
          citedLessonTitle: 'Lesson 1',
          confidence: TutorConfidence.high,
          shouldEscalate: false,
          matchedChunksCount: 2,
        ),
      );
      await tester.pumpAndSettle();

      // 3. CourseFormSheet rapid double-tap
      final createCompleter = Completer<Course>();
      final courseRepo = _CountingCourseRepo(createCompleter: createCompleter);
      final courseContainer = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _CountingAuthRepo(initialProfile: _userFor(UserRole.creator)),
          ),
          courseRepositoryProvider.overrideWithValue(courseRepo),
        ],
      );
      addTearDown(courseContainer.dispose);
      await courseContainer.read(authControllerProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: courseContainer,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: CourseFormSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Course title'),
        'Figma UI Systems Cohort',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Design tokens, Auto Layout, and developer handoff.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Price (PKR)'),
        '2499',
      );
      final createButton = find.byType(ElevatedButton);
      await tester.ensureVisible(createButton);
      final createCenter = tester.getCenter(createButton);

      await tester.tapAt(createCenter);
      await tester.pump();
      await tester.tapAt(createCenter);
      await tester.pump();

      expect(courseRepo.createCourseCalls, 1);
      createCompleter.complete(
        Course(
          id: 'c-single',
          creatorId: 'adv-creator',
          title: 'Figma UI Systems Cohort',
          description: 'Design tokens, Auto Layout, and developer handoff.',
          pricePkr: 2499,
          inviteCode: 'FIGMA26',
          isPublished: false,
          isFlagged: false,
          createdAt: DateTime.utc(2026, 12, 30),
        ),
      );
      await tester.pumpAndSettle();
    });
  });
}
