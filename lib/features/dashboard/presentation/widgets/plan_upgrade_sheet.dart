import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../dashboard_providers.dart';

/// Opens the simulated PKR subscription upgrade bottom sheet.
Future<bool?> showPlanUpgradeSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (context) => const PlanUpgradeSheet(),
  );
}

/// Shows a quota-exceeded snackbar with an inline "Upgrade Plan" action.
void showQuotaExceededSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      backgroundColor: AppColors.surfaceElevated,
      content: Text(message),
      action: SnackBarAction(
        label: 'Upgrade Plan',
        textColor: AppColors.amber,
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to update plan. Please try again.'),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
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

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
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
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Studio Subscription Plans', style: textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Simulated PKR billing — upgrade instantly to unlock higher course, student, and AI quotas.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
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
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Color(0xFF1A1205),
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
    final courseLimitText =
        plan.maxCourses == null ? 'Unlimited courses' : '${plan.maxCourses} ${plan.maxCourses == 1 ? 'course' : 'courses'}';

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.amber.withValues(alpha: 0.12)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(
            color: isSelected ? AppColors.amber : AppColors.border,
            width: isSelected ? 1.8 : 1,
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
                  color: isSelected ? AppColors.amber : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(plan.label, style: textTheme.titleMedium),
                ),
                if (isCurrent)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'CURRENT',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  ),
                Text(
                  'PKR ${plan.pricePkr}/mo',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.amber,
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
