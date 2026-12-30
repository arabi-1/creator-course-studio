import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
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

  final _formKey = GlobalKey<FormState>();
  final _walletController = TextEditingController();
  int _selectedMethod = 0;
  bool _isProcessing = false;

  @override
  void dispose() {
    _walletController.dispose();
    super.dispose();
  }

  Future<void> _confirmPayment() async {
    if (_isProcessing) return;
    if (!(_formKey.currentState?.validate() ?? true)) return;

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
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Could not complete enrollment. Please try again.');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    final colors = context.studioColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: colors.onErrorSurface)),
        backgroundColor: colors.errorSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;
    final course = widget.course;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.coralSurface,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Icon(
                      Icons.payments_rounded,
                      color: colors.onCoralSurface,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Simulated PKR Checkout',
                          style: textTheme.titleLarge,
                        ),
                        Text(
                          'Demo billing flow — no real payment is charged',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: colors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (course.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        course.description,
                        style: textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Course Access', style: textTheme.bodyMedium),
                        Text(
                          'PKR ${course.pricePkr}',
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.onCoralSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                          ? colors.coralSurface
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(
                        color: _selectedMethod == i
                            ? AppColors.primary
                            : colors.outline,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _selectedMethod == i
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: _selectedMethod == i
                              ? AppColors.primary
                              : colors.onSurfaceMuted,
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
              const SizedBox(height: 8),
              TextFormField(
                controller: _walletController,
                enabled: !_isProcessing,
                keyboardType: TextInputType.text,
                inputFormatters: InputValidators.standardTextFormatters(
                  maxLength: 34,
                ),
                decoration: const InputDecoration(
                  labelText: 'Wallet mobile or PK IBAN (optional)',
                  hintText: '03001234567 or PK36SCBL0000001123456702',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
                validator: (value) =>
                    InputValidators.validatePakistaniWalletOrIban(
                  value,
                  required: false,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _isProcessing ? null : _confirmPayment,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 19),
                label: Text(
                  _isProcessing
                      ? 'Confirming Payment...'
                      : 'Pay PKR ${course.pricePkr} & Enroll',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
