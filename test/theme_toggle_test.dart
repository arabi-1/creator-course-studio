import 'package:creator_course_studio/core/theme/theme_provider.dart';
import 'package:creator_course_studio/features/auth/domain/auth_repository.dart';
import 'package:creator_course_studio/features/auth/domain/user_profile.dart';
import 'package:creator_course_studio/features/auth/domain/user_role.dart';
import 'package:creator_course_studio/features/auth/presentation/auth_providers.dart';
import 'package:creator_course_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyAuthRepo implements AuthRepository {
  @override
  Stream<String?> authStateChanges() => const Stream<String?>.empty();

  @override
  String? get currentUserId => null;

  @override
  Future<UserProfile?> getCurrentProfile() async => null;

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

void main() {
  testWidgets(
      'ThemeToggleButton defaults to Light Mode and toggles cleanly to Dark Mode and back',
      (WidgetTester tester) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_EmptyAuthRepo()),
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

    // Default matches Stitch preview: Light Mode
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);

    // Toggle to Dark Mode
    await tester.tap(find.byKey(const Key('theme-toggle-button')));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);

    // Toggle back to Light Mode
    await tester.tap(find.byKey(const Key('theme-toggle-button')));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);
  });
}
