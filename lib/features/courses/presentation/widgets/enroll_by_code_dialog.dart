import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../domain/course.dart';
import '../courses_providers.dart';
import 'pkr_checkout_sheet.dart';

/// Prompts a student to enter a course invite code, handles free enrollment
/// directly, or hands off paid courses to [showPkrCheckoutSheet].
Future<void> showEnrollByCodeFlow(
  BuildContext context,
  WidgetRef ref,
) async {
  final foundCourse = await showDialog<Course>(
    context: context,
    builder: (context) => const _EnrollByCodeDialog(),
  );

  if (foundCourse == null || !context.mounted) return;

  if (foundCourse.isFree) {
    try {
      await ref.read(studentEnrolledCoursesProvider.notifier).enrollInCourse(
            course: foundCourse,
            amountPaidPkr: 0,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Enrolled in "${foundCourse.title}"!'),
        ),
      );
    } on AppException catch (error) {
      if (!context.mounted) return;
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
    }
    return;
  }

  final enrolled = await showPkrCheckoutSheet(context, course: foundCourse);
  if (enrolled == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Payment confirmed (PKR ${foundCourse.pricePkr})! Enrolled in "${foundCourse.title}".',
        ),
      ),
    );
  }
}

class _EnrollByCodeDialog extends ConsumerStatefulWidget {
  const _EnrollByCodeDialog();

  @override
  ConsumerState<_EnrollByCodeDialog> createState() =>
      _EnrollByCodeDialogState();
}

class _EnrollByCodeDialogState extends ConsumerState<_EnrollByCodeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  bool _isSearching = false;
  String? _errorMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    if (_isSearching) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });

    try {
      final normalizedCode =
          InputValidators.normalizeInviteCode(_codeController.text);
      final course = await ref
          .read(studentEnrolledCoursesProvider.notifier)
          .lookupCourseByCode(normalizedCode);

      if (!mounted) return;
      if (course == null) {
        setState(() {
          _errorMessage =
              'No published course found for "$normalizedCode".';
        });
        return;
      }

      Navigator.of(context).pop(course);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not look up that code. Check your connection.';
      });
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return AlertDialog(
      title: const Text('Enroll by Invite Code'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enter the course invite code shared by your creator (e.g. PKAI2026).',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _codeController,
              enabled: !_isSearching,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              inputFormatters: InputValidators.standardTextFormatters(
                maxLength: 24,
              ),
              onFieldSubmitted: (_) => _lookup(),
              decoration: const InputDecoration(
                labelText: 'Invite code',
                hintText: 'PKAI2026',
                prefixIcon: Icon(Icons.qr_code_rounded),
              ),
              validator: InputValidators.validateInviteCode,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onErrorSurface,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSearching ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(110, 42)),
          onPressed: _isSearching ? null : _lookup,
          child: _isSearching
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.onPrimary,
                  ),
                )
              : const Text('Continue'),
        ),
      ],
    );
  }
}
