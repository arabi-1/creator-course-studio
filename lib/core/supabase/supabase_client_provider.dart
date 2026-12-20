import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_constants.dart';
import '../errors/app_exception.dart';

/// Exposes the initialized [SupabaseClient] via Riverpod so repositories remain
/// testable and decoupled from global singletons.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  if (!EnvConfig.isConfigured) {
    throw const ConfigurationException(
      'Supabase is not configured. Provide SUPABASE_URL and SUPABASE_ANON_KEY '
      'using --dart-define or --dart-define-from-file=.env.',
    );
  }
  return Supabase.instance.client;
});
