import 'user_profile.dart';
import 'user_role.dart';

/// Contract for authentication & user profile persistence.
///
/// Abstracted behind an interface so auth flows and role routing remain
/// unit-testable without a live Supabase backend.
abstract interface class AuthRepository {
  /// Emits the authenticated user's ID whenever auth state changes, or `null`
  /// when signed out.
  Stream<String?> authStateChanges();

  /// Returns the currently signed-in user's ID, or `null`.
  String? get currentUserId;

  /// Fetches the current authenticated user's profile from `public.profiles`.
  Future<UserProfile?> getCurrentProfile();

  /// Signs in with email and password and returns the user's [UserProfile].
  Future<UserProfile> signIn({
    required String email,
    required String password,
  });

  /// Creates a new user account with the selected [role] (`creator` or
  /// `student`) and returns the newly created [UserProfile].
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  });

  /// Signs out the current user.
  Future<void> signOut();
}
