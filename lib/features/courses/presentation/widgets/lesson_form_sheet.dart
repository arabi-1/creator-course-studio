import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../domain/lesson.dart';
import '../courses_providers.dart';
import 'media_picker_helper.dart';

/// Opens a modal bottom sheet to create or edit a lesson (video upload/URL + transcript).
Future<Lesson?> showLessonFormSheet(
  BuildContext context, {
  required String courseId,
  required String moduleId,
  Lesson? existingLesson,
}) {
  return showModalBottomSheet<Lesson>(
    context: context,
    isScrollControlled: true,
    builder: (context) => LessonFormSheet(
      courseId: courseId,
      moduleId: moduleId,
      existingLesson: existingLesson,
    ),
  );
}

class LessonFormSheet extends ConsumerStatefulWidget {
  const LessonFormSheet({
    super.key,
    required this.courseId,
    required this.moduleId,
    this.existingLesson,
  });

  final String courseId;
  final String moduleId;
  final Lesson? existingLesson;

  @override
  ConsumerState<LessonFormSheet> createState() => _LessonFormSheetState();
}

class _LessonFormSheetState extends ConsumerState<LessonFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _videoUrlController;
  late final TextEditingController _durationController;
  late final TextEditingController _transcriptController;
  late final TextEditingController _summaryController;

  late bool _isPublished;
  bool _isUploadingVideo = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingLesson != null;

  @override
  void initState() {
    super.initState();
    final lesson = widget.existingLesson;
    _titleController = TextEditingController(text: lesson?.title ?? '');
    _videoUrlController = TextEditingController(text: lesson?.videoUrl ?? '');
    _durationController = TextEditingController(
      text: lesson != null ? lesson.durationSeconds.toString() : '300',
    );
    _transcriptController =
        TextEditingController(text: lesson?.transcript ?? '');
    _summaryController = TextEditingController(text: lesson?.summary ?? '');
    _isPublished = lesson?.isPublished ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _videoUrlController.dispose();
    _durationController.dispose();
    _transcriptController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _uploadVideo() async {
    if (_isSaving || _isUploadingVideo) return;
    setState(() => _isUploadingVideo = true);
    try {
      final picked = await pickMediaFile(type: FileType.video);
      if (picked == null) return;

      final url = await ref
          .read(courseDetailProvider(widget.courseId).notifier)
          .uploadMedia(
            folder: 'videos/${widget.courseId}',
            fileName: picked.name,
            bytes: picked.bytes,
          );

      if (!mounted) return;
      _videoUrlController.text = url;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video uploaded to course-media bucket.')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Video upload failed. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _isUploadingVideo = false);
    }
  }

  Future<void> _submit() async {
    if (_isSaving || _isUploadingVideo) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final duration =
          int.tryParse(InputValidators.sanitizeText(_durationController.text)) ??
              0;
      final cleanTitle = InputValidators.sanitizeText(_titleController.text);
      final videoUrl = InputValidators.sanitizeText(_videoUrlController.text);
      final transcript = InputValidators.sanitizeText(
        _transcriptController.text,
        collapseNewlines: false,
      );
      final summary = InputValidators.sanitizeText(
        _summaryController.text,
        collapseNewlines: false,
      );
      final notifier = ref.read(courseDetailProvider(widget.courseId).notifier);

      final Lesson saved;
      if (_isEditing) {
        saved = await notifier.updateLesson(
          lessonId: widget.existingLesson!.id,
          title: cleanTitle,
          videoUrl: videoUrl.isEmpty ? null : videoUrl,
          clearVideoUrl: videoUrl.isEmpty,
          durationSeconds: duration,
          transcript: transcript,
          summary: summary,
          isPublished: _isPublished,
        );
      } else {
        saved = await notifier.addLesson(
          moduleId: widget.moduleId,
          title: cleanTitle,
          videoUrl: videoUrl.isEmpty ? null : videoUrl,
          durationSeconds: duration,
          transcript: transcript.isEmpty ? null : transcript,
          summary: summary.isEmpty ? null : summary,
          isPublished: _isPublished,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on AppException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Could not save lesson. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 20 + bottomInset),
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
              Text(
                _isEditing ? 'Edit Lesson' : 'Add Lesson',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Upload an MP4 video to Supabase Storage or paste a direct video URL.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: InputValidators.standardTextFormatters(
                  maxLength: 100,
                ),
                decoration: const InputDecoration(
                  labelText: 'Lesson title',
                  hintText: 'e.g. Positioning Your Freelance Niche',
                  prefixIcon: Icon(Icons.play_lesson_outlined),
                ),
                validator: (value) => InputValidators.validateTitle(
                  value,
                  fieldLabel: 'lesson title',
                  minLength: 3,
                  maxLength: 100,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _videoUrlController,
                      enabled: !_isSaving && !_isUploadingVideo,
                      keyboardType: TextInputType.url,
                      inputFormatters: InputValidators.standardTextFormatters(
                        maxLength: 2048,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Video URL (MP4)',
                        hintText: 'https://... or upload video',
                        prefixIcon: Icon(Icons.videocam_outlined),
                      ),
                      validator: (value) => InputValidators.validateHttpUrl(
                        value,
                        fieldLabel: 'video URL',
                        required: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(100, 50),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: (_isSaving || _isUploadingVideo)
                          ? null
                          : _uploadVideo,
                      icon: _isUploadingVideo
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Upload'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _durationController,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                inputFormatters: InputValidators.standardTextFormatters(
                  maxLength: 8,
                ),
                decoration: const InputDecoration(
                  labelText: 'Estimated duration (seconds)',
                  hintText: 'e.g. 420',
                  prefixIcon: Icon(Icons.timer_outlined),
                ),
                validator: InputValidators.validateDurationSeconds,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _summaryController,
                enabled: !_isSaving,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: InputValidators.standardTextFormatters(
                  maxLength: 2000,
                  singleLine: false,
                ),
                decoration: const InputDecoration(
                  labelText: 'Lesson summary (optional)',
                  hintText: 'Key takeaways shown under the video player',
                  alignLabelWithHint: true,
                ),
                validator: (value) => InputValidators.validateDescription(
                  value,
                  fieldLabel: 'lesson summary',
                  minLength: 5,
                  maxLength: 2000,
                  required: false,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _transcriptController,
                enabled: !_isSaving,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: InputValidators.standardTextFormatters(
                  maxLength: 10000,
                  singleLine: false,
                ),
                decoration: const InputDecoration(
                  labelText: 'Lesson transcript (for AI Studio & AI Tutor)',
                  hintText:
                      'Paste or type the lesson transcript so AI agents can generate quizzes and ground tutor answers...',
                  alignLabelWithHint: true,
                ),
                validator: (value) => InputValidators.validateTranscript(
                  value,
                  fieldLabel: 'lesson transcript',
                  minLength: 10,
                  maxLength: 10000,
                  required: false,
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isPublished,
                activeThumbColor: AppColors.primary,
                title: const Text('Published lesson'),
                subtitle: Text(
                  'Visible to enrolled students immediately.',
                  style: textTheme.bodySmall,
                ),
                onChanged: _isSaving
                    ? null
                    : (value) => setState(() => _isPublished = value),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: (_isSaving || _isUploadingVideo) ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Text(_isEditing ? 'Save Lesson' : 'Add Lesson'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
