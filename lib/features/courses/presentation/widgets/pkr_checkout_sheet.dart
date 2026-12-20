import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/course.dart';
import '../courses_providers.dart';

/// Opens a simulated PKR checkout bottom sheet for paid courses (`pricePkr > 0`).
/// Returns `true` if enrollment succeeded.
Future<bool?> showPkrCheckoutSheet(
  BuildContext context, {
  required Course course,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (context) => PkrCheckoutSheet(course: course),
  );
}

class PkrCheckoutSheet extends ConsumerStatefulWidget {
  const PkrCheckoutSheet({super.key, required this.course});

  final Course course;

  @override
  ConsumerState<PkrCheckoutSheet> createState() => _PkrCheckoutSheetState();
}

class _PkrCheckoutSheetState extends ConsumerState<PkrCheckoutSheet> {
  static const _methods = [
    ('JazzCash', 'Instant mobile wallet confirmation'),
    ('Easypaisa', 'Fast PKR wallet checkout'),
    ('SadaPay / NayaPay', 'Local debit card transfer'),
  ];

  int _selectedMethod = 0;
  bool _isProcessing = false;

  Future<void> _confirmPayment() async {
    setState(() => _isProcessing = true);
    try {
      await ref.read(studentEnrolledCoursesProvider.notifier).enrollInCourse(
            course: widget.course,
            amountPaidPkr: widget.course.pricePkr,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
          content: const Text('Could not complete enrollment. Please try again.'),
          backgroundColor: AppColors.error.withValues(alpha: 0.92),
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final course = widget.course;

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
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.payments_rounded,
                    color: AppColors.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Simulated PKR Checkout', style: textTheme.titleLarge),
                      Text(
                        'Demo billing flow — no real payment is charged',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title, style: textTheme.titleMedium),
                  if (course.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      course.description,
                      style: textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const Divider(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Course Access', style: textTheme.bodyMedium),
                      Text(
                        'PKR ${course.pricePkr}',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Select payment method', style: textTheme.titleSmall),
            const SizedBox(height: 10),
            for (var i = 0; i < _methods.length; i++) ...[
              InkWell(
                borderRadius: BorderRadius.circular(AppRadii.md),
                onTap: _isProcessing
                    ? null
                    : () => setState(() => _selectedMethod = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedMethod == i
                        ? AppColors.amber.withValues(alpha: 0.12)
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: _selectedMethod == i
                          ? AppColors.amber
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedMethod == i
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: _selectedMethod == i
                            ? AppColors.amber
                            : AppColors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_methods[i].$1, style: textTheme.titleSmall),
                            Text(_methods[i].$2, style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _confirmPayment,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Color(0xFF1A1205),
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                _isProcessing
                    ? 'Confirming Payment...'
                    : 'Pay PKR ${course.pricePkr} & Enroll',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
