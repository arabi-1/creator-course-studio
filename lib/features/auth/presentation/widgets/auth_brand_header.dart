import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/theme_toggle_button.dart';

/// Studio brand lockup with live Sun/Moon theme toggle used across Auth screens.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: const Icon(
                Icons.play_lesson_rounded,
                color: AppColors.onPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Creator Course Studio',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'AI-Powered Studio for Pakistani Creators',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onCoralSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const ThemeToggleButton(),
          ],
        ),
        const SizedBox(height: 24),
        Text(title, style: textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(subtitle, style: textTheme.bodyMedium),
      ],
    );
  }
}

/// Warning banner displayed if Supabase `--dart-define` keys are missing.
class SupabaseConfigBanner extends StatelessWidget {
  const SupabaseConfigBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (EnvConfig.isConfigured) return const SizedBox.shrink();
    final colors = context.studioColors;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.coralSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: colors.onCoralSurface,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Supabase environment keys are not set. Pass SUPABASE_URL and '
              'SUPABASE_ANON_KEY via --dart-define to enable live auth.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onCoralSurface,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
