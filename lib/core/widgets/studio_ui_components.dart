import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Signature Stitch Hero AppBar: rounded bottom (`18px`), Slate-Teal (`#3F6575`)
/// in Light Mode and Obsidian-Slate (`#141B20`) in Dark Mode.
class StudioHeroHeader extends StatelessWidget {
  const StudioHeroHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadii.lg),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.heroSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineLarge?.copyWith(
                            color: colors.onHeroSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Wrap(
                      spacing: 8,
                      children: actions,
                    ),
                  ],
                ],
              ),
              if (bottom != null) ...[
                const SizedBox(height: 14),
                bottom!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular icon button matching Stitch `button-hero-icon` / `button-icon`.
class StudioCircleIconButton extends StatelessWidget {
  const StudioCircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.onHeroSurface = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool onHeroSurface;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: onHeroSurface ? colors.heroPill : colors.surfaceCard,
        shape: CircleBorder(
          side: onHeroSurface
              ? BorderSide.none
              : BorderSide(color: colors.outline),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Badge(
                isLabelVisible: badgeCount > 0,
                backgroundColor: AppColors.primary,
                textColor: AppColors.onPrimary,
                label: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(fontSize: 10),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: onHeroSurface ? colors.onHeroPill : colors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Semantic full-pill status / AI / coral badge following Stitch tokens.
enum StudioBadgeVariant { ai, coral, success, error, neutral }

class StudioPillBadge extends StatelessWidget {
  const StudioPillBadge({
    super.key,
    required this.label,
    required this.variant,
    this.icon,
  });

  final String label;
  final StudioBadgeVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;

    final (bg, fg, border) = switch (variant) {
      StudioBadgeVariant.ai => (colors.aiSurface, colors.onAiSurface, null),
      StudioBadgeVariant.coral => (
        colors.coralSurface,
        colors.onCoralSurface,
        null
      ),
      StudioBadgeVariant.success => (
        colors.successSurface,
        colors.onSuccessSurface,
        null
      ),
      StudioBadgeVariant.error => (
        colors.errorSurface,
        colors.onErrorSurface,
        null
      ),
      StudioBadgeVariant.neutral => (
        colors.surfaceElevated,
        colors.onSurface,
        colors.outline
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: border != null ? Border.all(color: border) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stitch segmented pill tab bar (`surfaceElevated` outer pill + `1px outline`).
class StudioSegmentedTabs<T> extends StatelessWidget {
  const StudioSegmentedTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.usePrimaryActiveInLight = false,
  });

  final List<(T value, String label)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Video Player uses coral active pill in both modes; Approval Inbox uses
  /// Slate-Teal hero surface in Light and coral primary in Dark.
  final bool usePrimaryActiveInLight;

  @override
  Widget build(BuildContext context) {
    final colors = context.studioColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final activeBg = (isDark || usePrimaryActiveInLight)
        ? AppColors.primary
        : colors.heroSurface;
    final activeFg = (isDark || usePrimaryActiveInLight)
        ? AppColors.onPrimary
        : colors.onHeroSurface;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected == value ? activeBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: selected == value ? activeFg : colors.onSurface,
                        ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Clean fallback view displayed when a deep-linked route parameter (`courseId`
/// or `lessonId`) is malformed (e.g. `/course/-------`) or does not exist.
class ResourceNotFoundView extends StatelessWidget {
  const ResourceNotFoundView({
    super.key,
    required this.title,
    required this.message,
    required this.onGoBack,
  });

  final String title;
  final String message;
  final VoidCallback onGoBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colors.coralSurface,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                    child: Icon(
                      Icons.search_off_rounded,
                      color: colors.onCoralSurface,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: onGoBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
