import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/core/errors/app_exception.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RoutingAuthRepository implements AuthRepository {
  UserProfile? _active;

  static final Map<String, UserProfile> _accounts = {
    'zainab@creatorstudio.pk': UserProfile(
      id: 'creator-1',
      fullName: 'Zainab Tariq',
      email: 'zainab@creatorstudio.pk',
      role: UserRole.creator,
      plan: SubscriptionPlan.creator,
      aiGenerationsUsed: 4,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
    'hamza@student.pk': UserProfile(
      id: 'student-1',
      fullName: 'Hamza Raza',
      email: 'hamza@student.pk',
      role: UserRole.student,
      plan: SubscriptionPlan.free,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 3,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
    'admin@creatorstudio.pk': UserProfile(
      id: 'admin-1',
      fullName: 'Bilal Ahmed',
      email: 'admin@creatorstudio.pk',
      role: UserRole.admin,
      plan: SubscriptionPlan.pro,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
    'blocked@student.pk': UserProfile(
      id: 'blocked-1',
      fullName: 'Suspended User',
      email: 'blocked@student.pk',
      role: UserRole.student,
      plan: SubscriptionPlan.free,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 0,
      isSuspended: true,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
  };

  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => _active?.id;

  @override
  Future<UserProfile?> getCurrentProfile() async => _active;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final found = _accounts[email.toLowerCase()];
    if (found == null || password != 'DemoPass123!') {
      throw const AppAuthException(
        'Incorrect email or password. Please try again.',
      );
    }
    _active = found;
    return found;
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final created = UserProfile(
      id: 'signup-1',
      fullName: fullName,
      email: email,
      role: role,
      plan: SubscriptionPlan.free,
      aiGenerationsUsed: 0,
      tutorQuestionsUsed: 0,
      isSuspended: false,
      createdAt: DateTime.utc(2026, 12, 20),
    );
    _active = created;
    return created;
  }

  @override
  Future<void> signOut() async {
    _active = null;
  }
}

void main() {
  testWidgets(
      'Sign-in routes Creator, Student, Admin, and Suspended accounts cleanly and signs out',
      (WidgetTester tester) async {
    final authRepo = _RoutingAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
        child: const CreatorCourseStudioApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Starts on Login
    expect(find.text('Welcome back'), findsOneWidget);

    Future<void> loginAs(String email) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        email,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'DemoPass123!',
      );
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();
    }

    // 2. Creator sign-in -> /creator -> sign-out
    await loginAs('zainab@creatorstudio.pk');
    expect(find.text('Creator Studio'), findsOneWidget);
    expect(find.text('Assalam-o-Alaikum, Zainab Tariq'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // 3. Student sign-in -> /student -> sign-out
    await loginAs('hamza@student.pk');
    expect(find.text('My Learning'), findsOneWidget);
    expect(find.text('Welcome, Hamza Raza'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // 4. Admin sign-in -> /admin -> sign-out
    await loginAs('admin@creatorstudio.pk');
    expect(find.text('Admin Moderation'), findsOneWidget);
    expect(find.text('Signed in as Bilal Ahmed'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // 5. Suspended account -> /suspended
    await loginAs('blocked@student.pk');
    expect(find.textContaining('Suspended'), findsWidgets);
  });
}
