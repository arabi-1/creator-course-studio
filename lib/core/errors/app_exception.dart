import 'package:supabase_flutter/supabase_flutter.dart';

/// Base application exception for clean error propagation across layers.
class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

/// Authentication & session related errors.
class AppAuthException extends AppException {
  const AppAuthException(super.message, {super.code, super.cause});
}

/// Configuration error (e.g., missing SUPABASE_URL or SUPABASE_ANON_KEY).
class ConfigurationException extends AppException {
  const ConfigurationException(super.message);
}

/// Thrown when a user exceeds their [SubscriptionPlan] limit.
class QuotaExceededException extends AppException {
  const QuotaExceededException(super.message, {super.code});
}

/// Thrown when a requested course, module, lesson, or route resource does not exist.
class NotFoundException extends AppException {
  const NotFoundException(super.message, {super.code, super.cause});
}

/// Converts raw SDK / network errors into user-friendly [AppException]s.
AppException mapToAppException(Object error) {
  if (error is AppException) return error;

  if (error is StateError) {
    return NotFoundException(
      'The requested course or lesson could not be found.',
      code: 'not_found',
      cause: error,
    );
  }

  if (error is AuthException) {
    final normalized = error.message.toLowerCase();
    if (normalized.contains('invalid login credentials')) {
      return AppAuthException(
        'Incorrect email or password. Please try again.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (normalized.contains('user already registered')) {
      return AppAuthException(
        'An account with this email already exists. Try signing in instead.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (normalized.contains('email not confirmed')) {
      return AppAuthException(
        'Please confirm your email address before signing in.',
        code: error.statusCode,
        cause: error,
      );
    }
    return AppAuthException(
      error.message,
      code: error.statusCode,
      cause: error,
    );
  }

  if (error is PostgrestException) {
    if (error.code == 'PGRST116' || error.code == '22P02') {
      return NotFoundException(
        'The requested course or lesson could not be found.',
        code: error.code,
        cause: error,
      );
    }
    return AppException(
      error.message.isNotEmpty
          ? error.message
          : 'A database error occurred. Please try again.',
      code: error.code,
      cause: error,
    );
  }

  if (error is FunctionException) {
    final details = error.details;
    String? serverMessage;
    String? serverCode;
    if (details is Map) {
      serverMessage = details['error'] as String?;
      serverCode = details['code'] as String?;
    } else if (details is String && details.trim().isNotEmpty) {
      serverMessage = details.trim();
    }

    final message = serverMessage ??
        error.reasonPhrase ??
        'AI service request failed (HTTP ${error.status}).';

    if (error.status == 429) {
      return QuotaExceededException(
        message,
        code: serverCode ?? 'quota_exceeded',
      );
    }

    if (error.status == 401 || error.status == 403) {
      return AppAuthException(
        message,
        code: serverCode ?? '${error.status}',
        cause: error,
      );
    }

    return AppException(
      message,
      code: serverCode ?? '${error.status}',
      cause: error,
    );
  }

  return AppException(
    'Something went wrong. Please check your connection and try again.',
    cause: error,
  );
}
