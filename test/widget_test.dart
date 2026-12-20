import 'package:creator_course_studio/core/constants/app_constants.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository([this._profile]);

  UserProfile? _profile;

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
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> signOut() async {
    _profile = null;
  }
}

UserProfile _sampleProfile(UserRole role) {
  return UserProfile(
    id: 'user-${role.value}',
    fullName: 'Test ${role.label}',
    email: '${role.value}@creatorstudio.pk',
    role: role,
    plan: SubscriptionPlan.free,
    aiGenerationsUsed: 0,
    tutorQuestionsUsed: 0,
    isSuspended: false,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  testWidgets(
      'Unauthenticated user redirects to Login and can navigate to Sign Up',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Creator'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Join as Creator'), findsOneWidget);

    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();

    expect(find.text('Join as Student'), findsOneWidget);
  });

  testWidgets('Authenticated Creator redirects to Creator Studio dashboard',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(_sampleProfile(UserRole.creator)),
          ),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Creator Studio'), findsOneWidget);
    expect(find.text('Assalam-o-Alaikum, Test Creator'), findsOneWidget);
  });

  testWidgets('Authenticated Student redirects to My Learning dashboard',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(_sampleProfile(UserRole.student)),
          ),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('My Learning'), findsOneWidget);
    expect(find.text('Welcome, Test Student'), findsOneWidget);
  });

  testWidgets('Authenticated Admin redirects to Admin Moderation dashboard',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(_sampleProfile(UserRole.admin)),
          ),
        ],
        child: const CreatorCourseStudioApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Admin Moderation'), findsOneWidget);
    expect(find.text('Signed in as Test Admin'), findsOneWidget);
  });
}
