import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/course.dart';
import '../courses_providers.dart';
import 'media_picker_helper.dart';

/// Opens a modal bottom sheet to create a new course or edit an existing one.
Future<Course?> showCourseFormSheet(
  BuildContext context, {
  Course? existingCourse,
}) {
  return showModalBottomSheet<Course>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (context) => CourseFormSheet(existingCourse: existingCourse),
  );
}

class CourseFormSheet extends ConsumerStatefulWidget {
  const CourseFormSheet({super.key, this.existingCourse});

  final Course? existingCourse;

  @override
  ConsumerState<CourseFormSheet> createState() => _CourseFormSheetState();
}

class _CourseFormSheetState extends ConsumerState<CourseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _thumbnailController;

  late bool _isPublished;
  bool _isUploadingThumbnail = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingCourse != null;

  @override
  void initState() {
    super.initState();
    final course = widget.existingCourse;
    _titleController = TextEditingController(text: course?.title ?? '');
    _descriptionController =
        TextEditingController(text: course?.description ?? '');
    _priceController = TextEditingController(
      text: course != null ? course.pricePkr.toString() : '0',
    );
    _thumbnailController =
        TextEditingController(text: course?.thumbnailUrl ?? '');
    _isPublished = course?.isPublished ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _thumbnailController.dispose();
    super.dispose();
  }

  Future<void> _uploadThumbnail() async {
    setState(() => _isUploadingThumbnail = true);
    try {
      final picked = await pickMediaFile(type: FileType.image);
      if (picked == null) return;

      final url = await ref.read(creatorCoursesProvider.notifier).uploadMedia(
            folder: 'thumbnails',
            fileName: picked.name,
            bytes: picked.bytes,
          );

      if (!mounted) return;
      _thumbnailController.text = url;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thumbnail uploaded to course-media.')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Failed to upload thumbnail. Please try again.');
    } finally {
      if (mounted) setState(() => _isUploadingThumbnail = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final price = int.tryParse(_priceController.text.trim()) ?? 0;
      final thumb = _thumbnailController.text.trim();
      final controller = ref.read(creatorCoursesProvider.notifier);

      final Course result;
      if (_isEditing) {
        result = await controller.updateCourse(
          courseId: widget.existingCourse!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          pricePkr: price,
          thumbnailUrl: thumb.isEmpty ? null : thumb,
          clearThumbnailUrl: thumb.isEmpty,
          isPublished: _isPublished,
        );
      } else {
        result = await controller.createCourse(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          pricePkr: price,
          thumbnailUrl: thumb.isEmpty ? null : thumb,
          isPublished: _isPublished,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Could not save course. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error.withValues(alpha: 0.92),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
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
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEditing ? 'Edit Course' : 'Create New Course',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? 'Update course details, pricing, or publish visibility.'
                    : 'An 8-character student invite code is generated automatically.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Course title',
                  hintText: 'e.g. Freelancing & AI Workflows in Pakistan',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').length < 3) {
                    return 'Enter a title with at least 3 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                enabled: !_isSaving,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What will Pakistani learners achieve in this course?',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Please provide a short course description.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _priceController,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Price (PKR)',
                  hintText: '0 for free, e.g. 2499',
                  prefixText: 'PKR ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter 0 or a positive PKR amount.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _thumbnailController,
                      enabled: !_isSaving && !_isUploadingThumbnail,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Thumbnail URL (optional)',
                        hintText: 'Paste image URL or upload',
                        prefixIcon: Icon(Icons.image_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(104, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: (_isSaving || _isUploadingThumbnail)
                          ? null
                          : _uploadThumbnail,
                      icon: _isUploadingThumbnail
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined, size: 18),
                      label: const Text('Upload'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isPublished,
                activeThumbColor: AppColors.amber,
                title: const Text('Publish course'),
                subtitle: Text(
                  'Published courses can be joined by students with the invite code.',
                  style: textTheme.bodySmall,
                ),
                onChanged: _isSaving
                    ? null
                    : (value) => setState(() => _isPublished = value),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: (_isSaving || _isUploadingThumbnail) ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Color(0xFF1A1205),
                        ),
                      )
                    : Text(_isEditing ? 'Save Changes' : 'Create Course'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
