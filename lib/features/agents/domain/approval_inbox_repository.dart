import 'approval_item.dart';

/// Contract for the Creator Human-in-the-Loop Approval Inbox.
abstract interface class ApprovalInboxRepository {
  /// Fetches all inbox items for [creatorId], newest first.
  Future<List<ApprovalItem>> getCreatorInbox(String creatorId);

  /// Approves a pending item, executing its agent-specific publish/notification
  /// side effect and marking `approval_inbox.status = 'approved'`.
  Future<ApprovalItem> approveItem({
    required ApprovalItem item,
    Map<String, dynamic>? editedPayload,
  });

  /// Rejects a pending item (`status = 'rejected'`) without publishing.
  Future<ApprovalItem> rejectItem(ApprovalItem item);
}
