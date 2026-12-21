import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared brand constants & radius tokens from Stitch (`creator_course_studio_design_system.md`).
class AppColors {
  const AppColors._();

  // Brand accents shared across Light & Dark themes
  static const Color primary = Color(0xFFFF7F45);
  static const Color onPrimary = Color(0xFF111827);
  static const Color coral = Color(0xFFFF7F45);
  static const Color amber = Color(0xFFFF7F45);
  static const Color aiViolet = Color(0xFF8B5CF6);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF0EA5E9);

  // Light Mode tokens
  static const Color lightBackground = Color(0xFFF6F7F9);
  static const Color lightSurfaceCard = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEEF0F4);
  static const Color lightHeroSurface = Color(0xFF3F6575);
  static const Color lightOnHeroSurface = Color(0xFFFFFFFF);
  static const Color lightHeroSurfaceMuted = Color(0xFFE2EDF2);
  static const Color lightHeroPill = Color(0xFF2E4C59);
  static const Color lightOutline = Color(0xFFE2E5EC);
  static const Color lightOnSurface = Color(0xFF111827);
  static const Color lightOnSurfaceMuted = Color(0xFF6B7280);

  // Dark Mode tokens
  static const Color darkBackground = Color(0xFF0E1316);
  static const Color darkSurfaceCard = Color(0xFF161E24);
  static const Color darkSurfaceElevated = Color(0xFF1E2830);
  static const Color darkHeroSurface = Color(0xFF141B20);
  static const Color darkOnHeroSurface = Color(0xFFF4F5F7);
  static const Color darkHeroSurfaceMuted = Color(0xFF9CA3AF);
  static const Color darkHeroPill = Color(0xFF1E2830);
  static const Color darkOutline = Color(0xFF26323B);
  static const Color darkOnSurface = Color(0xFFF4F5F7);
  static const Color darkOnSurfaceMuted = Color(0xFF9CA3AF);
}

/// Shared Stitch border radii (`sm: 8`, `control: 12`, `card: 18`, `full: 9999`).
class AppRadii {
  const AppRadii._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18;
  static const double xl = 24;
  static const double full = 9999;
}

/// Semantic dual-theme surface & pill palette attached to [ThemeData.extensions].
@immutable
class StudioColors extends ThemeExtension<StudioColors> {
  const StudioColors({
    required this.background,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.heroSurface,
    required this.onHeroSurface,
    required this.heroSurfaceMuted,
    required this.heroPill,
    required this.onHeroPill,
    required this.outline,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.aiSurface,
    required this.onAiSurface,
    required this.coralSurface,
    required this.onCoralSurface,
    required this.successSurface,
    required this.onSuccessSurface,
    required this.errorSurface,
    required this.onErrorSurface,
  });

  final Color background;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color heroSurface;
  final Color onHeroSurface;
  final Color heroSurfaceMuted;
  final Color heroPill;
  final Color onHeroPill;
  final Color outline;
  final Color onSurface;
  final Color onSurfaceMuted;
  final Color aiSurface;
  final Color onAiSurface;
  final Color coralSurface;
  final Color onCoralSurface;
  final Color successSurface;
  final Color onSuccessSurface;
  final Color errorSurface;
  final Color onErrorSurface;

  static const light = StudioColors(
    background: AppColors.lightBackground,
    surfaceCard: AppColors.lightSurfaceCard,
    surfaceElevated: AppColors.lightSurfaceElevated,
    heroSurface: AppColors.lightHeroSurface,
    onHeroSurface: AppColors.lightOnHeroSurface,
    heroSurfaceMuted: AppColors.lightHeroSurfaceMuted,
    heroPill: AppColors.lightHeroPill,
    onHeroPill: Color(0xFFFFFFFF),
    outline: AppColors.lightOutline,
    onSurface: AppColors.lightOnSurface,
    onSurfaceMuted: AppColors.lightOnSurfaceMuted,
    aiSurface: Color(0xFFF3EFFE),
    onAiSurface: Color(0xFF5B21B6),
    coralSurface: Color(0xFFFFF0E8),
    onCoralSurface: Color(0xFF9A3412),
    successSurface: Color(0xFFECFDF5),
    onSuccessSurface: Color(0xFF065F46),
    errorSurface: Color(0xFFFEF2F2),
    onErrorSurface: Color(0xFF991B1B),
  );

  static const dark = StudioColors(
    background: AppColors.darkBackground,
    surfaceCard: AppColors.darkSurfaceCard,
    surfaceElevated: AppColors.darkSurfaceElevated,
    heroSurface: AppColors.darkHeroSurface,
    onHeroSurface: AppColors.darkOnHeroSurface,
    heroSurfaceMuted: AppColors.darkHeroSurfaceMuted,
    heroPill: AppColors.darkHeroPill,
    onHeroPill: Color(0xFFF4F5F7),
    outline: AppColors.darkOutline,
    onSurface: AppColors.darkOnSurface,
    onSurfaceMuted: AppColors.darkOnSurfaceMuted,
    aiSurface: Color(0xFF231B38),
    onAiSurface: Color(0xFFC4B5FD),
    coralSurface: Color(0xFF2D1D16),
    onCoralSurface: Color(0xFFFFB088),
    successSurface: Color(0xFF112820),
    onSuccessSurface: Color(0xFF6EE7B7),
    errorSurface: Color(0xFF2D1619),
    onErrorSurface: Color(0xFFFCA5A5),
  );

  @override
  StudioColors copyWith({
    Color? background,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? heroSurface,
    Color? onHeroSurface,
    Color? heroSurfaceMuted,
    Color? heroPill,
    Color? onHeroPill,
    Color? outline,
    Color? onSurface,
    Color? onSurfaceMuted,
    Color? aiSurface,
    Color? onAiSurface,
    Color? coralSurface,
    Color? onCoralSurface,
    Color? successSurface,
    Color? onSuccessSurface,
    Color? errorSurface,
    Color? onErrorSurface,
  }) {
    return StudioColors(
      background: background ?? this.background,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      heroSurface: heroSurface ?? this.heroSurface,
      onHeroSurface: onHeroSurface ?? this.onHeroSurface,
      heroSurfaceMuted: heroSurfaceMuted ?? this.heroSurfaceMuted,
      heroPill: heroPill ?? this.heroPill,
      onHeroPill: onHeroPill ?? this.onHeroPill,
      outline: outline ?? this.outline,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      aiSurface: aiSurface ?? this.aiSurface,
      onAiSurface: onAiSurface ?? this.onAiSurface,
      coralSurface: coralSurface ?? this.coralSurface,
      onCoralSurface: onCoralSurface ?? this.onCoralSurface,
      successSurface: successSurface ?? this.successSurface,
      onSuccessSurface: onSuccessSurface ?? this.onSuccessSurface,
      errorSurface: errorSurface ?? this.errorSurface,
      onErrorSurface: onErrorSurface ?? this.onErrorSurface,
    );
  }

  @override
  StudioColors lerp(ThemeExtension<StudioColors>? other, double t) {
    if (other is! StudioColors) return this;
    return StudioColors(
      background: Color.lerp(background, other.background, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      onHeroSurface: Color.lerp(onHeroSurface, other.onHeroSurface, t)!,
      heroSurfaceMuted:
          Color.lerp(heroSurfaceMuted, other.heroSurfaceMuted, t)!,
      heroPill: Color.lerp(heroPill, other.heroPill, t)!,
      onHeroPill: Color.lerp(onHeroPill, other.onHeroPill, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      aiSurface: Color.lerp(aiSurface, other.aiSurface, t)!,
      onAiSurface: Color.lerp(onAiSurface, other.onAiSurface, t)!,
      coralSurface: Color.lerp(coralSurface, other.coralSurface, t)!,
      onCoralSurface: Color.lerp(onCoralSurface, other.onCoralSurface, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      onSuccessSurface:
          Color.lerp(onSuccessSurface, other.onSuccessSurface, t)!,
      errorSurface: Color.lerp(errorSurface, other.errorSurface, t)!,
      onErrorSurface: Color.lerp(onErrorSurface, other.onErrorSurface, t)!,
    );
  }
}

extension StudioThemeContext on BuildContext {
  StudioColors get studioColors =>
      Theme.of(this).extension<StudioColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? StudioColors.dark
          : StudioColors.light);
}

/// Dual-theme builder implementing the Stitch design tokens in both Light & Dark modes.
class AppTheme {
  const AppTheme._();

  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        tokens: StudioColors.light,
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        tokens: StudioColors.dark,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required StudioColors tokens,
  }) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: tokens.coralSurface,
      onPrimaryContainer: tokens.onCoralSurface,
      secondary: tokens.heroSurface,
      onSecondary: tokens.onHeroSurface,
      secondaryContainer: tokens.surfaceElevated,
      onSecondaryContainer: tokens.onSurface,
      tertiary: AppColors.aiViolet,
      onTertiary: Colors.white,
      tertiaryContainer: tokens.aiSurface,
      onTertiaryContainer: tokens.onAiSurface,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: tokens.errorSurface,
      onErrorContainer: tokens.onErrorSurface,
      surface: tokens.surfaceCard,
      onSurface: tokens.onSurface,
      onSurfaceVariant: tokens.onSurfaceMuted,
      outline: tokens.outline,
      outlineVariant: tokens.outline,
      shadow: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
      scrim: Colors.black.withValues(alpha: 0.5),
      inverseSurface:
          isDark ? AppColors.lightSurfaceCard : AppColors.darkHeroSurface,
      onInverseSurface:
          isDark ? AppColors.lightOnSurface : AppColors.darkOnSurface,
      inversePrimary: AppColors.primary,
      surfaceContainerLowest: tokens.background,
      surfaceContainerLow: tokens.surfaceCard,
      surfaceContainer: tokens.surfaceElevated,
      surfaceContainerHigh: tokens.surfaceElevated,
      surfaceContainerHighest: tokens.surfaceElevated,
    );

    final baseTextTheme = GoogleFonts.interTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );

    final headingStyle = GoogleFonts.plusJakartaSans(
      color: tokens.onSurface,
      fontWeight: FontWeight.w700,
    );

    final textTheme = baseTextTheme.copyWith(
      displaySmall: headingStyle.copyWith(
        fontSize: 28,
        height: 1.2,
        letterSpacing: -0.4,
      ),
      headlineLarge: headingStyle.copyWith(
        fontSize: 24,
        height: 1.25,
        letterSpacing: -0.4,
      ),
      headlineMedium: headingStyle.copyWith(
        fontSize: 20,
        height: 1.3,
        letterSpacing: -0.3,
      ),
      headlineSmall: headingStyle.copyWith(
        fontSize: 17,
        height: 1.3,
        letterSpacing: -0.2,
      ),
      titleLarge: headingStyle.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: headingStyle.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleSmall: headingStyle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        color: tokens.onSurface,
        fontSize: 15,
        height: 1.47,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: tokens.onSurfaceMuted,
        fontSize: 14,
        height: 1.43,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: tokens.onSurfaceMuted,
        fontSize: 12,
        height: 1.35,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        color: tokens.onSurface,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        color: tokens.onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        color: tokens.onSurfaceMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      textTheme: textTheme,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: headingStyle.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: tokens.onSurface),
      ),
      cardTheme: CardThemeData(
        color: tokens.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: tokens.outline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: tokens.outline),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: tokens.onSurfaceMuted, fontSize: 14),
        labelStyle: TextStyle(color: tokens.onSurfaceMuted, fontSize: 14),
        prefixIconColor: tokens.onSurfaceMuted,
        suffixIconColor: tokens.onSurfaceMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: tokens.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: tokens.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.error, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: tokens.surfaceElevated,
          disabledForegroundColor: tokens.onSurfaceMuted,
          elevation: 0,
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: tokens.surfaceElevated,
          foregroundColor: tokens.onSurface,
          side: BorderSide(color: tokens.outline),
          minimumSize: const Size(double.infinity, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor:
              isDark ? AppColors.primary : tokens.onCoralSurface,
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceElevated,
        selectedColor: tokens.coralSurface,
        side: BorderSide(color: tokens.outline),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          color: tokens.onSurface,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? AppColors.primary : tokens.heroSurface;
            }
            return tokens.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? AppColors.onPrimary : tokens.onHeroSurface;
            }
            return tokens.onSurface;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: tokens.outline)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          textStyle: WidgetStatePropertyAll(
            GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.heroSurface,
        contentTextStyle: TextStyle(
          color: tokens.onHeroSurface,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.outline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
