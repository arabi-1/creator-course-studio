import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../domain/auth_repository.dart';
import '../domain/user_profile.dart';
import '../domain/user_role.dart';

/// Supabase-backed implementation of [AuthRepository].
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  static const _profilesTable = 'profiles';

  @override
  Stream<String?> authStateChanges() {
    return _client.auth.onAuthStateChange.map((event) => event.session?.user.id);
  }

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<UserProfile?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final data = await _client
          .from(_profilesTable)
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        return _ensureProfileRow(user);
      }

      return UserProfile.fromJson(data);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException(
          'Unable to complete sign-in. Please try again.',
        );
      }

      final profile = await getCurrentProfile();
      if (profile == null) {
        throw const AppAuthException(
          'Your profile could not be loaded. Please contact support.',
        );
      }
      return profile;
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (role == UserRole.admin) {
      throw const AppAuthException(
        'Admin accounts cannot be created via self-registration.',
      );
    }

    try {
      final trimmedName = fullName.trim();
      final trimmedEmail = email.trim();

      final response = await _client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {
          'full_name': trimmedName,
          'role': role.value,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException(
          'Could not create your account. Please try again.',
        );
      }

      // If email confirmation is enabled in Supabase, session will be null
      // until the user verifies their email link.
      if (response.session == null) {
        throw const AppAuthException(
          'Account created! Please check your email inbox to confirm your address before signing in.',
          code: 'email_confirmation_required',
        );
      }

      // Fetch profile created by the `on_auth_user_created` DB trigger, or
      // upsert as a resilient fallback.
      final existing = await _client
          .from(_profilesTable)
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (existing != null) {
        return UserProfile.fromJson(existing);
      }

      final inserted = await _client
          .from(_profilesTable)
          .upsert({
            'id': user.id,
            'full_name': trimmedName,
            'email': trimmedEmail,
            'role': role.value,
          })
          .select()
          .single();

      return UserProfile.fromJson(inserted);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  Future<UserProfile> _ensureProfileRow(User user) async {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final rawRole = (metadata['role'] as String?) ?? 'student';
    final safeRole = rawRole == UserRole.creator.value
        ? UserRole.creator.value
        : UserRole.student.value;
    final fullName = (metadata['full_name'] as String?) ?? '';

    final inserted = await _client
        .from(_profilesTable)
        .upsert({
          'id': user.id,
          'full_name': fullName,
          'email': user.email ?? '',
          'role': safeRole,
        })
        .select()
        .single();

    return UserProfile.fromJson(inserted);
  }
}
