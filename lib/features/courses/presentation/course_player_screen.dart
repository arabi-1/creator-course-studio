import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/widgets/studio_ui_components.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../domain/course_aggregates.dart';
import '../domain/lesson.dart';
import '../domain/lesson_progress.dart';
import 'courses_providers.dart';

enum _PlayerTab { modules, summary, transcript, quiz }

/// Student Video Course Player screen matching Stitch: 16:9 Chewie video,
/// Course Progress bar, Ask AI Tutor / Take Quiz pill buttons, Segmented Tabs,
/// and collapsible Module Accordions with coral lesson icons.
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
  _PlayerTab _activeTab = _PlayerTab.modules;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Timer? _progressTimer;

  bool _isInitializingPlayer = false;
  bool _isTogglingComplete = false;
  String? _playerError;
  bool _markedCurrentLessonComplete = false;
  int _lastSavedSecond = -1;

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.studentDashboard);
    }
  }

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
      final isHttpScheme =
          uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
      if (!isHttpScheme || uri.host.trim().isEmpty) {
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
          playedColor: AppColors.primary,
          handleColor: AppColors.primary,
          bufferedColor: AppColors.darkSurfaceElevated,
          backgroundColor: AppColors.darkOutline,
        ),
        placeholder: Container(color: AppColors.darkBackground),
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
    if (_isTogglingComplete) return;
    setState(() => _isTogglingComplete = true);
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
    } finally {
      if (mounted) setState(() => _isTogglingComplete = false);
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
    final isRouteIdValid = InputValidators.isValidRouteId(widget.courseId);
    final detailAsync = isRouteIdValid
        ? ref.watch(courseDetailProvider(widget.courseId))
        : AsyncValue<CourseDetail>.error(
            const NotFoundException('Invalid or malformed course link.'),
            StackTrace.empty,
          );
    final progressAsync = isRouteIdValid
        ? ref.watch(courseLessonProgressProvider(widget.courseId))
        : const AsyncValue<Map<String, LessonProgress>>.data({});
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    final detail = detailAsync.valueOrNull;
    final allLessons = detail?.allLessons ?? const <Lesson>[];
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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail?.course.title ?? 'Course Player',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.headlineSmall,
            ),
            if (activeLesson != null)
              Text(
                activeLesson.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.outline),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, _) {
          if (!isRouteIdValid ||
              error is NotFoundException ||
              error is StateError) {
            return ResourceNotFoundView(
              title: 'Course not found',
              message:
                  'This course link is invalid or the course does not exist.',
              onGoBack: _navigateBack,
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: colors.onErrorSurface,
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
          );
        },
        data: (courseDetail) {
          final progressMap =
              progressAsync.valueOrNull ?? const <String, LessonProgress>{};
          final lessons = courseDetail.allLessons;

          if (_activeLessonId == null && lessons.isNotEmpty) {
            final initial = _resolveInitialLesson(courseDetail, progressMap);
            if (initial != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _activeLessonId == null) {
                  unawaited(_selectLesson(initial, progressMap));
                }
              });
            }
          }

          final currentLesson = activeLesson;
          final completedCount = lessons
              .where((l) => progressMap[l.id]?.completed == true)
              .length;
          final progressRatio = lessons.isEmpty
              ? 0.0
              : (completedCount / lessons.length).clamp(0.0, 1.0);
          final progressPercent = (progressRatio * 100).round();

          return Column(
            children: [
              _buildVideoSurface(currentLesson, progressMap),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Course Progress Bar
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Course Progress',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$progressPercent% complete',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.onCoralSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      child: LinearProgressIndicator(
                        value: progressRatio,
                        minHeight: 8,
                        backgroundColor: colors.surfaceElevated,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Stitch 2-col Pill Buttons: Ask AI Tutor & Take Quiz
                    if (currentLesson != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: colors.aiSurface,
                                foregroundColor: colors.onAiSurface,
                                side: BorderSide(color: colors.outline),
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              onPressed: () => context.push(
                                '${AppRoutes.studentDashboard}/course/${widget.courseId}/tutor',
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.smart_toy_rounded, size: 18),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Ask AI Tutor',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              onPressed: () => context.push(
                                '${AppRoutes.studentDashboard}/lesson/${currentLesson.id}/quiz',
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.quiz_outlined, size: 18),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Take Quiz',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Segmented Pill Tabs: Modules | Summary | Transcript | Quiz
                      StudioSegmentedTabs<_PlayerTab>(
                        selected: _activeTab,
                        usePrimaryActiveInLight: true,
                        options: const [
                          (_PlayerTab.modules, 'Modules'),
                          (_PlayerTab.summary, 'Summary'),
                          (_PlayerTab.transcript, 'Transcript'),
                          (_PlayerTab.quiz, 'Quiz'),
                        ],
                        onChanged: (tab) => setState(() => _activeTab = tab),
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (_activeTab == _PlayerTab.summary &&
                        currentLesson != null) ...[
                      _LessonSummaryCard(
                        lesson: currentLesson,
                        progress: progressMap[currentLesson.id],
                        onToggleComplete: () => _toggleManualComplete(
                          currentLesson,
                          progressMap[currentLesson.id],
                        ),
                      ),
                    ] else if (_activeTab == _PlayerTab.transcript &&
                        currentLesson != null) ...[
                      _LessonTranscriptCard(lesson: currentLesson),
                    ] else if (_activeTab == _PlayerTab.quiz &&
                        currentLesson != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Lesson Knowledge Check',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const StudioPillBadge(
                                    label: 'MCQ Quiz',
                                    variant: StudioBadgeVariant.ai,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Test your understanding of "${currentLesson.title}" and record your score.',
                                style: textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: () => context.push(
                                  '${AppRoutes.studentDashboard}/lesson/${currentLesson.id}/quiz',
                                ),
                                icon: const Icon(Icons.quiz_rounded, size: 18),
                                label: const Text('Launch Lesson Quiz'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      if (currentLesson != null) ...[
                        _LessonSummaryCard(
                          lesson: currentLesson,
                          progress: progressMap[currentLesson.id],
                          onToggleComplete: () => _toggleManualComplete(
                            currentLesson,
                            progressMap[currentLesson.id],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (courseDetail.modules.isEmpty || lessons.isEmpty)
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
                        for (var i = 0; i < courseDetail.modules.length; i++) ...[
                          _CurriculumModuleAccordion(
                            initiallyExpanded: i == 0,
                            entry: courseDetail.modules[i],
                            activeLessonId: currentLesson?.id,
                            progressMap: progressMap,
                            onSelectLesson: (lesson) =>
                                _selectLesson(lesson, progressMap),
                          ),
                          const SizedBox(height: 12),
                        ],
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
    final maxVideoHeight =
        (MediaQuery.sizeOf(context).height * 0.44).clamp(160.0, 440.0);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxVideoHeight),
      child: Container(
        width: double.infinity,
        color: AppColors.darkBackground,
        alignment: Alignment.center,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Center(
            child: _isInitializingPlayer
                ? const CircularProgressIndicator(color: AppColors.primary)
                : _playerError != null
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              color: AppColors.primary,
                              size: 34,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _playerError!,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.darkOnSurfaceMuted,
                                  ),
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
                                color: AppColors.darkOnSurfaceMuted,
                                size: 38,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                activeLesson == null
                                    ? 'Select a lesson to start watching'
                                    : 'No video attached to this lesson yet',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.darkOnSurfaceMuted,
                                    ),
                              ),
                            ],
                          ),
          ),
        ),
      ),
    );
  }
}

class _LessonTranscriptCard extends StatelessWidget {
  const _LessonTranscriptCard({required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasTranscript = lesson.transcript?.trim().isNotEmpty == true;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Lesson Transcript',
                    style: textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                const StudioPillBadge(
                  label: 'RAG Source',
                  variant: StudioBadgeVariant.ai,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              hasTranscript
                  ? lesson.transcript!.trim()
                  : 'No transcript available for this lesson yet.',
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonSummaryCard extends StatelessWidget {
  const _LessonSummaryCard({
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
    final colors = context.studioColors;
    final isCompleted = progress?.completed ?? false;
    final savedSec = progress?.lastPositionSeconds ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    lesson.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                const StudioPillBadge(
                  label: 'AI Notes',
                  variant: StudioBadgeVariant.ai,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              lesson.summary?.trim().isNotEmpty == true
                  ? lesson.summary!
                  : 'No summary published for this lesson yet.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StudioPillBadge(
                  label: lesson.formattedDuration,
                  variant: StudioBadgeVariant.neutral,
                  icon: Icons.timer_outlined,
                ),
                if (savedSec > 0 && !isCompleted)
                  StudioPillBadge(
                    label:
                        'Saved at ${savedSec ~/ 60}:${(savedSec % 60).toString().padLeft(2, '0')}',
                    variant: StudioBadgeVariant.coral,
                    icon: Icons.history_rounded,
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  onTap: onToggleComplete,
                  child: StudioPillBadge(
                    label: isCompleted ? 'Completed' : 'Mark Complete',
                    variant: isCompleted
                        ? StudioBadgeVariant.success
                        : StudioBadgeVariant.neutral,
                    icon: isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                  ),
                ),
              ],
            ),
            if (colors.outline != Colors.transparent) const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class _CurriculumModuleAccordion extends StatelessWidget {
  const _CurriculumModuleAccordion({
    required this.initiallyExpanded,
    required this.entry,
    required this.activeLessonId,
    required this.progressMap,
    required this.onSelectLesson,
  });

  final bool initiallyExpanded;
  final ModuleWithLessons entry;
  final String? activeLessonId;
  final Map<String, LessonProgress> progressMap;
  final ValueChanged<Lesson> onSelectLesson;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.studioColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          title: Text(
            entry.module.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
          subtitle: Text(
            '${entry.lessons.length} ${entry.lessons.length == 1 ? 'lesson' : 'lessons'}',
            style: textTheme.bodySmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          children: [
            Divider(color: colors.outline),
            const SizedBox(height: 8),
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
    final colors = context.studioColors;
    final isCompleted = progress?.completed ?? false;
    final savedSec = progress?.lastPositionSeconds ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.md),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? colors.coralSurface : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: isActive ? Border.all(color: AppColors.primary) : null,
        ),
        child: Row(
          children: [
            Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : isActive
                      ? Icons.play_circle_filled_rounded
                      : Icons.play_circle_outline_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                lesson.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (isActive ? textTheme.labelMedium : textTheme.bodyMedium)
                    ?.copyWith(
                  color: isActive ? colors.onCoralSurface : colors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isActive
                  ? 'Playing'
                  : savedSec > 0 && !isCompleted
                      ? '${savedSec ~/ 60}:${(savedSec % 60).toString().padLeft(2, '0')}'
                      : lesson.formattedDuration,
              style: textTheme.labelSmall?.copyWith(
                color: isActive ? colors.onCoralSurface : colors.onSurfaceMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
