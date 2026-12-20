/// Environment configuration & business-rule constants for Creator Course Studio.
///
/// Pass Supabase values at build/run time using `--dart-define`:
/// ```
/// flutter run \
///   --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=your-anon-key
/// ```
/// or `--dart-define-from-file=.env`.
class EnvConfig {
  const EnvConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;
}

/// Named route paths used by GoRouter.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String creatorDashboard = '/creator';
  static const String studentDashboard = '/student';
  static const String adminDashboard = '/admin';
  static const String suspended = '/suspended';
}

/// Subscription plan tiers and quota limits (PKR simulated billing).
enum SubscriptionPlan {
  free(
    id: 'free',
    label: 'Free',
    pricePkr: 0,
    maxCourses: 1,
    maxStudents: 25,
    maxAiGenerationsPerMonth: 3,
    maxTutorQuestionsPerMonth: 50,
    customBranding: false,
  ),
  creator(
    id: 'creator',
    label: 'Creator',
    pricePkr: 1999,
    maxCourses: 5,
    maxStudents: 500,
    maxAiGenerationsPerMonth: 50,
    maxTutorQuestionsPerMonth: 1000,
    customBranding: false,
  ),
  pro(
    id: 'pro',
    label: 'Pro',
    pricePkr: 4999,
    maxCourses: null, // Unlimited
    maxStudents: 2000,
    maxAiGenerationsPerMonth: 200,
    maxTutorQuestionsPerMonth: 5000,
    customBranding: true,
  );

  const SubscriptionPlan({
    required this.id,
    required this.label,
    required this.pricePkr,
    required this.maxCourses,
    required this.maxStudents,
    required this.maxAiGenerationsPerMonth,
    required this.maxTutorQuestionsPerMonth,
    required this.customBranding,
  });

  final String id;
  final String label;
  final int pricePkr;
  final int? maxCourses;
  final int maxStudents;
  final int maxAiGenerationsPerMonth;
  final int maxTutorQuestionsPerMonth;
  final bool customBranding;

  static SubscriptionPlan fromString(String value) {
    return SubscriptionPlan.values.firstWhere(
      (plan) => plan.id == value.toLowerCase(),
      orElse: () => SubscriptionPlan.free,
    );
  }
}
