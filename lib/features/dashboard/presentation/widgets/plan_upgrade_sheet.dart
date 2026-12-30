import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../dashboard_providers.dart';

/// Opens the simulated PKR subscription upgrade bottom sheet.
Future<bool?> showPlanUpgradeSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const PlanUpgradeSheet(),
  );
}

/// Shows a quota-exceeded snackbar with an inline "Upgrade Plan" action.
void showQuotaExceededSnackBar(BuildContext context, String message) {
  final colors = context.studioColors;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      backgroundColor: colors.heroSurface,
      content: Text(
        message,
        style: TextStyle(color: colors.onHeroSurface),
      ),
      action: SnackBarAction(
        label: 'Upgrade Plan',
        textColor: AppColors.primary,
        onPressed: () => showPlanUpgradeSheet(context),
      ),
    ),
  );
}

class PlanUpgradeSheet extends ConsumerStatefulWidget {
  const PlanUpgradeSheet({super.key});

  @override
  ConsumerState<PlanUpgradeSheet> createState() => _PlanUpgradeSheetState();
}

class _PlanUpgradeSheetState extends ConsumerState<PlanUpgradeSheet> {
  SubscriptionPlan? _selectedPlan;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _selectedPlan =
        ref.read(authControllerProvider).valueOrNull?.plan ??
            SubscriptionPlan.free;
  }

  Future<void> _confirmUpgrade() async {
    if (_isUpdating) return;
    final target = _selectedPlan;
    if (target == null) return;

    setState(() => _isUpdating = true);
    try {
      await ref.read(creatorAnalyticsProvider.notifier).upgradePlan(target);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Switched to ${target.label} Plan (PKR ${target.pricePkr}/mo — simulated billing).',
          ),
        ),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      final colors = context.studioColors;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message,
            style: TextStyle(color: colors.onErrorSurface),
          ),
          backgroundColor: colors.errorSurface,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      final colors = context.studioColors;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to update plan. Please try again.',
            style: TextStyle(color: colors.onErrorSurface),
          ),
          backgroundColor: colors.errorSurface,
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPlan =
        ref.watch(authControllerProvider).valueOrNull?.plan ??
            SubscriptionPlan.free;
    final selected = _selectedPlan ?? currentPlan;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Studio Subscription Plans', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Simulated PKR billing — upgrade instantly to unlock higher course, student, and AI quotas.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            for (final plan in SubscriptionPlan.values) ...[
              _PlanTierCard(
                plan: plan,
                isCurrent: plan == currentPlan,
                isSelected: plan == selected,
                onTap: _isUpdating
                    ? null
                    : () => setState(() => _selectedPlan = plan),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: (_isUpdating || selected == currentPlan)
                  ? null
                  : _confirmUpgrade,
              child: _isUpdating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Text(
                      selected == currentPlan
                          ? 'Current Active Plan'
                          : 'Confirm ${selected.label} Plan (PKR ${selected.pricePkr}/mo)',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanTierCard extends StatelessWidget {
  const _PlanTierCard({
    required this.plan,
    required this.isCurrent,
    required this.isSelected,
    required this.onTap,
  });

  final SubscriptionPlan plan;
  final bool isCurrent;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final courseLimitText = plan.maxCourses == null
        ? 'Unlimited courses'
        : '${plan.maxCourses} ${plan.maxCourses == 1 ? 'course' : 'courses'}';

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? colors.coralSurface : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(
            color: isSelected ? AppColors.primary : colors.outline,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color:
                      isSelected ? AppColors.primary : colors.onSurfaceMuted,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(plan.label, style: textTheme.titleMedium),
                ),
                if (isCurrent) ...[
                  const StudioPillBadge(
                    label: 'CURRENT',
                    variant: StudioBadgeVariant.success,
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  'PKR ${plan.pricePkr}/mo',
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.onCoralSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$courseLimitText • ${plan.maxStudents} students • '
              '${plan.maxAiGenerationsPerMonth} AI gens/mo • '
              '${plan.maxTutorQuestionsPerMonth} tutor Qs/mo'
              '${plan.customBranding ? ' • Custom branding' : ''}',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
