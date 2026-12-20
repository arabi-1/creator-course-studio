import '../../../../core/constants/app_constants.dart';

/// Application user roles aligned with `public.profiles.role`.
enum UserRole {
  creator('creator', 'Creator'),
  student('student', 'Student'),
  admin('admin', 'Admin');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  /// Default landing route for each role.
  String get homeRoute {
    return switch (this) {
      UserRole.creator => AppRoutes.creatorDashboard,
      UserRole.student => AppRoutes.studentDashboard,
      UserRole.admin => AppRoutes.adminDashboard,
    };
  }

  /// Roles selectable during self-service sign-up.
  static List<UserRole> get signUpRoles => const [
        UserRole.creator,
        UserRole.student,
      ];

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value.toLowerCase(),
      orElse: () => UserRole.student,
    );
  }
}
