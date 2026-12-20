import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/user_profile.dart';
import '../domain/user_role.dart';

/// Fallback repository used when `--dart-define` Supabase values are absent,
/// allowing the app shell and UI tests to boot cleanly with a clear banner.
class _UnconfiguredAuthRepository implements AuthRepository {
  const _UnconfiguredAuthRepository();

  static const _configError = ConfigurationException(
    'Supabase is not configured. Run with --dart-define=SUPABASE_URL=... '
    '--dart-define=SUPABASE_ANON_KEY=... or --dart-define-from-file=.env.',
  );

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
  }) async {
    throw _configError;
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    throw _configError;
  }

  @override
  Future<void> signOut() async {}
}

/// Provides the active [AuthRepository] implementation.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!EnvConfig.isConfigured) {
    return const _UnconfiguredAuthRepository();
  }
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAuthRepository(client);
});

/// Holds the currently authenticated [UserProfile], or `null` when signed out.
final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserProfile?>(AuthController.new);

class AuthController extends AsyncNotifier<UserProfile?> {
  StreamSubscription<String?>? _authSubscription;

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  Future<UserProfile?> build() async {
    final repository = ref.watch(authRepositoryProvider);

    _authSubscription?.cancel();
    _authSubscription = repository.authStateChanges().listen((userId) async {
      if (userId == null) {
        if (state.valueOrNull != null) {
          state = const AsyncData(null);
        }
        return;
      }

      if (state.valueOrNull?.id == userId) return;

      try {
        final profile = await repository.getCurrentProfile();
        state = AsyncData(profile);
      } catch (error, stackTrace) {
        state = AsyncError(mapToAppException(error), stackTrace);
      }
    });

    ref.onDispose(() {
      _authSubscription?.cancel();
      _authSubscription = null;
    });

    try {
      return await repository.getCurrentProfile();
    } catch (_) {
      return null;
    }
  }

  /// Signs in with email & password and updates auth state on success.
  /// Throws [AppException] on failure without discarding form UI state.
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final profile = await _repository.signIn(
      email: email,
      password: password,
    );
    state = AsyncData(profile);
    return profile;
  }

  /// Signs up a new Creator or Student account and updates auth state on success.
  /// Throws [AppException] on failure or when email confirmation is required.
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final profile = await _repository.signUp(
      fullName: fullName,
      email: email,
      password: password,
      role: role,
    );
    state = AsyncData(profile);
    return profile;
  }

  /// Re-fetches the latest profile (quota usage, plan tier, suspension status).
  Future<void> refreshProfile() async {
    try {
      final profile = await _repository.getCurrentProfile();
      state = AsyncData(profile);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  /// Signs out the current user and clears session state.
  Future<void> signOut() async {
    await _repository.signOut();
    state = const AsyncData(null);
  }
}
