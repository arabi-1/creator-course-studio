import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';

/// Compact circular Sun/Moon theme toggle button matching the Stitch AppBar specs.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({
    super.key,
    this.onHeroSurface = false,
  });

  /// When placed on the Slate-Teal / Obsidian-Slate Hero Header, uses the
  /// hero pill surface (`#2E4C59` Light / `#1E2830` Dark).
  final bool onHeroSurface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final colors = context.studioColors;

    return Tooltip(
      message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      child: Material(
        color: onHeroSurface ? colors.heroPill : colors.surfaceCard,
        shape: CircleBorder(
          side: onHeroSurface
              ? BorderSide.none
              : BorderSide(color: colors.outline, width: 1),
        ),
        child: InkWell(
          key: const Key('theme-toggle-button'),
          customBorder: const CircleBorder(),
          onTap: () => ref.read(themeModeProvider.notifier).toggle(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 120),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(isDark),
                size: 20,
                color: onHeroSurface ? colors.onHeroPill : colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
