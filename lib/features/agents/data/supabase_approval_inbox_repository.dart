import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../domain/approval_inbox_repository.dart';
import '../domain/approval_item.dart';

/// Supabase implementation of [ApprovalInboxRepository] with Human-in-the-Loop
/// publish and notification side effects on approval.
class SupabaseApprovalInboxRepository implements ApprovalInboxRepository {
  SupabaseApprovalInboxRepository(this._client);

  final SupabaseClient _client;

  static const _inboxTable = 'approval_inbox';
  static const _lessonsTable = 'lessons';
  static const _quizzesTable = 'quizzes';
  static const _notificationsTable = 'notifications';

  @override
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId) async {
    try {
      final rows = await _client
          .from(_inboxTable)
          .select()
          .eq('creator_id', creatorId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((row) => ApprovalItem.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  }) async {
    final transitioned = ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.approved,
      editedPayload: editedPayload,
    );

    final payload = transitioned.payload;

    try {
      switch (item.agentType) {
        case ApprovalAgentType.courseBuilder:
          await _applyCourseBuilderApproval(item, payload);
        case ApprovalAgentType.genaiStudio:
          await _applyGenAiStudioApproval(item, payload);
        case ApprovalAgentType.engagement:
          await _applyEngagementApproval(payload);
        case ApprovalAgentType.tutorEscalation:
          await _applyTutorEscalationApproval(payload);
      }

      final updated = await _client
          .from(_inboxTable)
          .update({
            'status': ApprovalStatus.approved.value,
            'payload': payload,
          })
          .eq('id', item.id)
          .select()
          .single();

      return ApprovalItem.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  @override
  Future<ApprovalItem> rejectItem(ApprovalItem item) async {
    ApprovalStateMachine.transition(
      item: item,
      targetStatus: ApprovalStatus.rejected,
    );

    try {
      final updated = await _client
          .from(_inboxTable)
          .update({'status': ApprovalStatus.rejected.value})
          .eq('id', item.id)
          .select()
          .single();

      return ApprovalItem.fromJson(updated);
    } catch (error) {
      throw mapToAppException(error);
    }
  }

  Future<void> _applyCourseBuilderApproval(
    ApprovalItem item,
    Map<String, dynamic> payload,
  ) async {
    final lessonId = item.lessonId ?? (payload['lesson_id'] as String?);
    if (lessonId == null || lessonId.trim().isEmpty) return;

    final summary = (payload['summary'] as String?)?.trim();
    if (summary != null && summary.isNotEmpty) {
      await _client
          .from(_lessonsTable)
          .update({'summary': summary, 'is_published': true})
          .eq('id', lessonId);
    }

    final questions = payload['questions'];
    if (questions is List && questions.isNotEmpty) {
      await _upsertPublishedQuiz(lessonId: lessonId, questions: questions);
    }
  }

  Future<void> _applyGenAiStudioApproval(
    ApprovalItem item,
    Map<String, dynamic> payload,
  ) async {
    final mode = (payload['mode'] as String?) ?? '';
    final draft = payload['draft'];
    final lessonId = item.lessonId;
    if (lessonId == null || draft is! Map<String, dynamic>) return;

    if (mode == 'summary') {
      final summary = (draft['summary'] as String?)?.trim();
      if (summary != null && summary.isNotEmpty) {
        await _client
            .from(_lessonsTable)
            .update({'summary': summary})
            .eq('id', lessonId);
      }
    } else if (mode == 'quiz') {
      final questions = draft['questions'];
      if (questions is List && questions.isNotEmpty) {
        await _upsertPublishedQuiz(lessonId: lessonId, questions: questions);
      }
    }
  }

  Future<void> _applyEngagementApproval(Map<String, dynamic> payload) async {
    final rowsToInsert = <Map<String, dynamic>>[];

    final personalized = payload['personalized_reminders'];
    if (personalized is List && personalized.isNotEmpty) {
      for (final raw in personalized.whereType<Map>()) {
        final studentId = (raw['student_id'] as String?)?.trim();
        final title = (raw['title'] as String?)?.trim();
        final body = (raw['body'] as String?)?.trim();
        if (studentId != null &&
            studentId.isNotEmpty &&
            title != null &&
            body != null) {
          rowsToInsert.add({
            'user_id': studentId,
            'title': title,
            'body': body,
          });
        }
      }
    }

    if (rowsToInsert.isEmpty) {
      final targets = (payload['target_student_ids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((id) => id.isNotEmpty)
              .toList(growable: false) ??
          const <String>[];
      final title = (payload['reminder_title'] as String?)?.trim() ??
          'Keep going with your course!';
      final body = (payload['reminder_body'] as String?)?.trim() ??
          'Your next lesson is ready whenever you are.';

      for (final studentId in targets) {
        rowsToInsert.add({
          'user_id': studentId,
          'title': title,
          'body': body,
        });
      }
    }

    if (rowsToInsert.isNotEmpty) {
      await _client.from(_notificationsTable).insert(rowsToInsert);
    }
  }

  Future<void> _applyTutorEscalationApproval(
    Map<String, dynamic> payload,
  ) async {
    final studentId = (payload['student_id'] as String?)?.trim();
    final reply = (payload['creator_reply'] as String?)?.trim();

    if (reply == null || reply.isEmpty) {
      throw const AppException(
        'Please enter a reply to send to the student before approving.',
        code: 'missing_creator_reply',
      );
    }

    if (studentId == null || studentId.isEmpty) return;

    final originalQuestion = (payload['question'] as String?)?.trim();
    final bodyText = originalQuestion != null && originalQuestion.isNotEmpty
        ? 'Re: "$originalQuestion"\n\n$reply'
        : reply;

    await _client.from(_notificationsTable).insert({
      'user_id': studentId,
      'title': 'Creator answered your question',
      'body': bodyText,
    });
  }

  Future<void> _upsertPublishedQuiz({
    required String lessonId,
    required List<dynamic> questions,
  }) async {
    final existing = await _client
        .from(_quizzesTable)
        .select('id')
        .eq('lesson_id', lessonId)
        .limit(1)
        .maybeSingle();

    if (existing != null) {
      await _client
          .from(_quizzesTable)
          .update({
            'questions_json': questions,
            'is_published': true,
          })
          .eq('id', existing['id'] as String);
    } else {
      await _client.from(_quizzesTable).insert({
        'lesson_id': lessonId,
        'questions_json': questions,
        'is_published': true,
      });
    }
  }
}
