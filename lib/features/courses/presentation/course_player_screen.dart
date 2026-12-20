import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../domain/course_aggregates.dart';
import '../domain/lesson.dart';
import '../domain/lesson_progress.dart';
import 'courses_providers.dart';

/// Student Course Detail & Video Player screen with saved playback resume,
/// periodic progress persistence, completion tracking, and module/lesson list.
class CoursePlayerScreen extends ConsumerStatefulWidget {
  const CoursePlayerScreen({
    super.key,
    required this.courseId,
  });

  final String courseId;

  @override
  ConsumerState<CoursePlayerScreen> createState() => _CoursePlayerScreenState();
}

class _CoursePlayerScreenState extends ConsumerState<CoursePlayerScreen> {
  String? _activeLessonId;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Timer? _progressTimer;

  bool _isInitializingPlayer = false;
  String? _playerError;
  bool _markedCurrentLessonComplete = false;
  int _lastSavedSecond = -1;

  @override
  void dispose() {
    _progressTimer?.cancel();
    unawaited(_persistCurrentPosition());
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _chewieController?.dispose();
    _chewieController = null;
    _videoController?.removeListener(_onVideoTick);
    _videoController?.dispose();
    _videoController = null;
  }

  Future<void> _selectLesson(
    Lesson lesson,
    Map<String, LessonProgress> progressMap,
  ) async {
    if (_activeLessonId == lesson.id && _chewieController != null) return;

    await _persistCurrentPosition();
    _disposeControllers();

    if (!mounted) return;
    setState(() {
      _activeLessonId = lesson.id;
      _playerError = null;
      _lastSavedSecond = -1;
      _markedCurrentLessonComplete = progressMap[lesson.id]?.completed ?? false;
      _isInitializingPlayer = lesson.hasVideo;
    });

    if (!lesson.hasVideo) return;

    try {
      final uri = Uri.tryParse(lesson.videoUrl!.trim());
      if (uri == null || !uri.hasScheme) {
        throw const AppException('Invalid lesson video URL.');
      }

      final videoController = VideoPlayerController.networkUrl(uri);
      await videoController.initialize();

      final savedProgress = progressMap[lesson.id];
      final durationSec = videoController.value.duration.inSeconds;
      final resumeSec = savedProgress?.lastPositionSeconds ?? 0;

      if (resumeSec > 0 && (durationSec <= 0 || resumeSec < durationSec - 3)) {
        await videoController.seekTo(Duration(seconds: resumeSec));
      }

      final chewieController = ChewieController(
        videoPlayerController: videoController,
        autoPlay: false,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.amber,
          handleColor: AppColors.coral,
          bufferedColor: AppColors.surfaceHighlight,
          backgroundColor: AppColors.border,
        ),
        placeholder: Container(color: Colors.black),
      );

      videoController.addListener(_onVideoTick);

      if (!mounted) {
        chewieController.dispose();
        videoController.dispose();
        return;
      }

      setState(() {
        _videoController = videoController;
        _chewieController = chewieController;
        _isInitializingPlayer = false;
      });

      _progressTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => unawaited(_persistCurrentPosition()),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitializingPlayer = false;
        _playerError = error is AppException
            ? error.message
            : 'Unable to load this video. Check your internet connection or video URL.';
      });
    }
  }

  void _onVideoTick() {
    final controller = _videoController;
    final lessonId = _activeLessonId;
    if (controller == null || lessonId == null) return;

    final value = controller.value;
    if (!value.isInitialized) return;

    final durationMs = value.duration.inMilliseconds;
    final positionMs = value.position.inMilliseconds;
    if (durationMs <= 0) return;

    final reachedCompletion = positionMs >= (durationMs * 0.90).round();
    if (reachedCompletion && !_markedCurrentLessonComplete) {
      _markedCurrentLessonComplete = true;
      unawaited(
        _saveProgress(
          lessonId: lessonId,
          positionSeconds: value.position.inSeconds,
          completed: true,
        ),
      );
    }
  }

  Future<void> _persistCurrentPosition() async {
    final controller = _videoController;
    final lessonId = _activeLessonId;
    if (controller == null || lessonId == null) return;
    if (!controller.value.isInitialized) return;

    final positionSec = controller.value.position.inSeconds;
    if (positionSec == _lastSavedSecond && !_markedCurrentLessonComplete) {
      return;
    }

    _lastSavedSecond = positionSec;
    await _saveProgress(
      lessonId: lessonId,
      positionSeconds: positionSec,
      completed: _markedCurrentLessonComplete,
    );
  }

  Future<void> _saveProgress({
    required String lessonId,
    required int positionSeconds,
    required bool completed,
  }) async {
    try {
      await ref
          .read(courseLessonProgressProvider(widget.courseId).notifier)
          .saveProgress(
            lessonId: lessonId,
            lastPositionSeconds: positionSeconds,
            completed: completed,
          );
    } catch (_) {
      // Background periodic saves fail silently to avoid interrupting playback.
    }
  }

  Future<void> _toggleManualComplete(
    Lesson lesson,
    LessonProgress? currentProgress,
  ) async {
    final nextCompleted = !(currentProgress?.completed ?? false);
    final posSec = _videoController?.value.isInitialized == true
        ? _videoController!.value.position.inSeconds
        : (currentProgress?.lastPositionSeconds ?? 0);

    _markedCurrentLessonComplete = nextCompleted;
    try {
      await ref
          .read(courseLessonProgressProvider(widget.courseId).notifier)
          .saveProgress(
            lessonId: lesson.id,
            lastPositionSeconds: posSec,
            completed: nextCompleted,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextCompleted
                ? 'Marked "${lesson.title}" as complete.'
                : 'Marked "${lesson.title}" as incomplete.',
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
    }
  }

  Lesson? _resolveInitialLesson(
    CourseDetail detail,
    Map<String, LessonProgress> progressMap,
  ) {
    final lessons = detail.allLessons;
    if (lessons.isEmpty) return null;
    for (final lesson in lessons) {
      if (progressMap[lesson.id]?.completed != true) return lesson;
    }
    return lessons.first;
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(courseDetailProvider(widget.courseId));
    final progressAsync =
        ref.watch(courseLessonProgressProvider(widget.courseId));
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(detailAsync.valueOrNull?.course.title ?? 'Course Player'),
      ),
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.amber),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 44,
                ),
                const SizedBox(height: 12),
                Text(
                  error is AppException
                      ? error.message
                      : 'Failed to load course lessons.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => ref
                      .read(courseDetailProvider(widget.courseId).notifier)
                      .refresh(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (detail) {
          final progressMap =
              progressAsync.valueOrNull ?? const <String, LessonProgress>{};
          final allLessons = detail.allLessons;

          if (_activeLessonId == null && allLessons.isNotEmpty) {
            final initial = _resolveInitialLesson(detail, progressMap);
            if (initial != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _activeLessonId == null) {
                  unawaited(_selectLesson(initial, progressMap));
                }
              });
            }
          }

          Lesson? activeLesson;
          if (_activeLessonId != null) {
            for (final lesson in allLessons) {
              if (lesson.id == _activeLessonId) {
                activeLesson = lesson;
                break;
              }
            }
          }
          activeLesson ??= allLessons.isNotEmpty ? allLessons.first : null;

          final completedCount = allLessons
              .where((l) => progressMap[l.id]?.completed == true)
              .length;

          return Column(
            children: [
              _buildVideoSurface(activeLesson, progressMap),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (activeLesson != null) ...[
                      _ActiveLessonHeader(
                        lesson: activeLesson,
                        progress: progressMap[activeLesson.id],
                        onToggleComplete: () => _toggleManualComplete(
                          activeLesson!,
                          progressMap[activeLesson.id],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    AppColors.aiViolet.withValues(alpha: 0.2),
                                foregroundColor: AppColors.textPrimary,
                                minimumSize: const Size(0, 44),
                              ),
                              onPressed: () => context.push(
                                '${AppRoutes.studentDashboard}/course/${widget.courseId}/tutor',
                              ),
                              icon: const Icon(
                                Icons.psychology_alt_rounded,
                                size: 18,
                                color: AppColors.aiViolet,
                              ),
                              label: const Text('Ask AI Tutor'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                              ),
                              onPressed: () => context.push(
                                '${AppRoutes.studentDashboard}/lesson/${activeLesson!.id}/quiz',
                              ),
                              icon: const Icon(
                                Icons.quiz_outlined,
                                size: 18,
                                color: AppColors.amber,
                              ),
                              label: const Text('Take Quiz'),
                            ),
                          ),
                        ],
                      ),
                      if (activeLesson.summary?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: 14),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.summarize_outlined,
                                      size: 18,
                                      color: AppColors.amber,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Lesson Summary',
                                      style: textTheme.titleSmall,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  activeLesson.summary!,
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Course Curriculum', style: textTheme.titleMedium),
                        Text(
                          '$completedCount/${allLessons.length} done',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.amber,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (detail.modules.isEmpty || allLessons.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'No published lessons are available in this course yet.',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      for (final moduleEntry in detail.modules) ...[
                        _CurriculumModuleSection(
                          entry: moduleEntry,
                          activeLessonId: activeLesson?.id,
                          progressMap: progressMap,
                          onSelectLesson: (lesson) =>
                              _selectLesson(lesson, progressMap),
                        ),
                        const SizedBox(height: 14),
                      ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVideoSurface(
    Lesson? activeLesson,
    Map<String, LessonProgress> progressMap,
  ) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: _isInitializingPlayer
            ? const CircularProgressIndicator(color: AppColors.amber)
            : _playerError != null
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          color: AppColors.coral,
                          size: 34,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _playerError!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (activeLesson != null) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () {
                              _activeLessonId = null;
                              unawaited(
                                _selectLesson(activeLesson, progressMap),
                              );
                            },
                            child: const Text('Retry Video'),
                          ),
                        ],
                      ],
                    ),
                  )
                : _chewieController != null
                    ? Chewie(controller: _chewieController!)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_outlined,
                            color: AppColors.textMuted,
                            size: 38,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activeLesson == null
                                ? 'Select a lesson to start watching'
                                : 'No video attached to this lesson yet',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
      ),
    );
  }
}

class _ActiveLessonHeader extends StatelessWidget {
  const _ActiveLessonHeader({
    required this.lesson,
    required this.progress,
    required this.onToggleComplete,
  });

  final Lesson lesson;
  final LessonProgress? progress;
  final VoidCallback onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isCompleted = progress?.completed ?? false;
    final savedSec = progress?.lastPositionSeconds ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(lesson.title, style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              avatar: const Icon(
                Icons.timer_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              label: Text(lesson.formattedDuration),
            ),
            if (savedSec > 0 && !isCompleted)
              Chip(
                avatar: const Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: AppColors.amber,
                ),
                label: Text('Saved at ${_formatSeconds(savedSec)}'),
              ),
            ActionChip(
              avatar: Icon(
                isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                size: 17,
                color: isCompleted ? AppColors.success : AppColors.textSecondary,
              ),
              label: Text(isCompleted ? 'Completed' : 'Mark Complete'),
              onPressed: onToggleComplete,
            ),
          ],
        ),
      ],
    );
  }

  String _formatSeconds(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _CurriculumModuleSection extends StatelessWidget {
  const _CurriculumModuleSection({
    required this.entry,
    required this.activeLessonId,
    required this.progressMap,
    required this.onSelectLesson,
  });

  final ModuleWithLessons entry;
  final String? activeLessonId;
  final Map<String, LessonProgress> progressMap;
  final ValueChanged<Lesson> onSelectLesson;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.module.title, style: textTheme.titleSmall),
            const SizedBox(height: 10),
            for (final lesson in entry.lessons) ...[
              _LessonRow(
                lesson: lesson,
                isActive: lesson.id == activeLessonId,
                progress: progressMap[lesson.id],
                onTap: () => onSelectLesson(lesson),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.lesson,
    required this.isActive,
    required this.progress,
    required this.onTap,
  });

  final Lesson lesson;
  final bool isActive;
  final LessonProgress? progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isCompleted = progress?.completed ?? false;
    final savedSec = progress?.lastPositionSeconds ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.md),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.amber.withValues(alpha: 0.14)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(
            color: isActive ? AppColors.amber : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : isActive
                      ? Icons.play_circle_fill_rounded
                      : Icons.play_circle_outline_rounded,
              color: isCompleted
                  ? AppColors.success
                  : isActive
                      ? AppColors.amber
                      : AppColors.textSecondary,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    style: textTheme.titleSmall?.copyWith(
                      color: isActive
                          ? AppColors.amber
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isCompleted
                        ? '${lesson.formattedDuration} • Completed'
                        : savedSec > 0
                            ? '${lesson.formattedDuration} • Resume at ${savedSec ~/ 60}:${(savedSec % 60).toString().padLeft(2, '0')}'
                            : lesson.formattedDuration,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
