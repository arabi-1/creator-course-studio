import 'dart:io';

import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/router/app_router.dart';
import 'package:creator_course_studio/core/theme/app_theme.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/features/auth/presentation/login_screen.dart';
import 'package:creator_course_studio/features/courses/domain/plan_quota_validator.dart';
import 'package:creator_course_studio/features/courses/presentation/widgets/course_form_sheet.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedRoleAuthRepo implements AuthRepository {
  _FixedRoleAuthRepo(this._profile);
  final UserProfile? _profile;

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();
  @override
  String? get currentUserId => _profile?.id;
  @override
  Future<UserProfile?> getCurrentProfile() async => _profile;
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

UserProfile _profileFor(UserRole role, {bool suspended = false}) {
  return UserProfile(
    id: 'sec-${role.value}',
    fullName: 'Security ${role.label}',
    email: '${role.value}@lessonspool.pk',
    role: role,
    plan: SubscriptionPlan.free,
    aiGenerationsUsed: 0,
    tutorQuestionsUsed: 0,
    isSuspended: suspended,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

void main() {
  group('RBAC & GoRouter Unauthorized Route Guards', () {
    testWidgets(
        'Unauthenticated visitor is blocked from all Creator, Student, and Admin routes',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FixedRoleAuthRepo(null)),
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
      for (final protectedPath in const [
        '/creator',
        '/creator/course/c-1',
        '/creator/ai-studio',
        '/creator/inbox',
        '/student',
        '/student/course/c-1',
        '/student/course/c-1/tutor',
        '/admin',
      ]) {
        router.go(protectedPath);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.login,
          reason: 'Unauthenticated access to $protectedPath must redirect to /login',
        );
      }
    });

    testWidgets(
        'Authenticated Student cannot access Creator Studio, Approval Inbox, or Admin Panel',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FixedRoleAuthRepo(_profileFor(UserRole.student)),
          ),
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
      for (final forbidden in const [
        '/creator',
        '/creator/inbox',
        '/creator/ai-studio',
        '/admin',
      ]) {
        router.go(forbidden);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.studentDashboard,
          reason: 'Student access to $forbidden must bounce to /student',
        );
      }
    });

    testWidgets(
        'Authenticated Creator cannot access Admin Moderation Panel or Student Dashboard',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FixedRoleAuthRepo(_profileFor(UserRole.creator)),
          ),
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
      for (final forbidden in const ['/admin', '/student']) {
        router.go(forbidden);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.creatorDashboard,
        );
      }
    });

    testWidgets(
        'Suspended user is isolated to /suspended regardless of target route',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FixedRoleAuthRepo(
              _profileFor(UserRole.creator, suspended: true),
            ),
          ),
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
      for (final path in const ['/creator', '/student', '/admin', '/login']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.suspended,
        );
      }
    });
  });

  group('SQL Injection, XSS & Malformed Input Validation Security', () {
    test('rejects SQLi, XSS, path traversal, and oversized invite codes', () {
      const maliciousPayloads = [
        "' OR 1=1 --",
        "' OR '1'='1",
        "PKAI26'; DROP TABLE courses;--",
        '<script>alert(1)</script>',
        '<img src=x onerror=alert(1)>',
        '../../etc/passwd',
        r'${jndi:ldap://evil}',
      ];

      for (final payload in maliciousPayloads) {
        expect(
          PlanQuotaValidator.validateInviteCode(payload),
          isNotNull,
          reason: 'Malicious invite payload must be rejected: $payload',
        );
      }

      // Oversized 2,000-character buffer
      expect(
        PlanQuotaValidator.validateInviteCode('A' * 2000),
        isNotNull,
      );
    });

    test('rejects XSS script tags, oversized strings, and negative/injected PKR prices',
        () {
      expect(
        PlanQuotaValidator.validateSafeTitle('<script>alert(1)</script>Figma'),
        isNotNull,
      );
      expect(
        PlanQuotaValidator.validateSafeTitle('<SCRIPT src="x"></SCRIPT>Course'),
        isNotNull,
      );
      expect(
        PlanQuotaValidator.validateSafeTitle('X' * 500),
        isNotNull,
      );

      for (final badPrice in const [
        '-1',
        '-99999',
        "100 OR 1=1",
        '<script>1</script>',
        '999999999',
      ]) {
        expect(
          PlanQuotaValidator.validatePkrPrice(badPrice),
          isNotNull,
          reason: 'Invalid PKR price must be rejected: $badPrice',
        );
      }
    });

    testWidgets(
        'LoginScreen and CourseFormSheet block SQLi/XSS & negative PKR form submissions cleanly',
        (WidgetTester tester) async {
      // 1. LoginScreen rejects SQLi non-email payload
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FixedRoleAuthRepo(null)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        "' OR 1=1 --",
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '123',
      );
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters.'),
        findsOneWidget,
      );

      // 2. CourseFormSheet rejects XSS title and negative PKR price
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FixedRoleAuthRepo(_profileFor(UserRole.creator)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: CourseFormSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Course title'),
        '<script>alert(1)</script>',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Valid description',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Price (PKR)'),
        '-2500',
      );
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Create Course'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Course'));
      await tester.pumpAndSettle();

      expect(find.text('HTML script tags are not allowed.'), findsOneWidget);
      expect(find.text('Enter 0 or a positive PKR amount.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Automated Secret-Hygiene & Credential Leak Source Scan', () {
    test(
        'lib/, web/, and landing-page/ contain zero hardcoded Gemini, Supabase service_role, or JWT secrets',
        () {
      const scannedDirs = ['lib', 'web', 'landing-page'];
      const textExtensions = {'.dart', '.html', '.css', '.js', '.json'};

      final secretPatterns = <(String, RegExp)>[
        ('Google / Gemini API key (AIza...)', RegExp(r'AIza[0-9A-Za-z\-_]{35}')),
        ('Supabase secret key (sb_secret_...)', RegExp(r'sb_secret_[0-9A-Za-z\-_]{16,}')),
        (
          'Hardcoded JWT token (eyJhbGci...)',
          RegExp(
            r'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9\.[A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+',
          ),
        ),
        ('Private sk- API token', RegExp(r'sk-[0-9A-Za-z]{32,}')),
        (
          'Hardcoded service_role assignment',
          RegExp(r'service_role[\s:=]+["\x27][A-Za-z0-9\-_\.]{16,}'),
        ),
      ];

      var scannedFileCount = 0;
      for (final dirName in scannedDirs) {
        final dir = Directory(dirName);
        if (!dir.existsSync()) continue;

        for (final entity in dir.listSync(recursive: true)) {
          if (entity is! File) continue;
          final lowerPath = entity.path.toLowerCase();
          final matchesExt =
              textExtensions.any((ext) => lowerPath.endsWith(ext));
          if (!matchesExt) continue;

          scannedFileCount += 1;
          final content = entity.readAsStringSync();
          for (final (label, pattern) in secretPatterns) {
            expect(
              pattern.hasMatch(content),
              isFalse,
              reason: 'Potential $label leak detected in ${entity.path}',
            );
          }
        }
      }

      expect(scannedFileCount, greaterThan(25));

      final gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('.env'));
      expect(gitignore, contains('*.env'));
    });
  });
}
