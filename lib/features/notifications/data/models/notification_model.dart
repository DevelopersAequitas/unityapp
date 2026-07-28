import 'package:unity/features/notifications/domain/entities/notification_item.dart';

class NotificationModel extends NotificationItem {
  const NotificationModel({
    required super.id,
    required super.type,
    required super.title,
    required super.body,
    super.createdAt,
    required super.payload,
    super.isRead = false,
    super.readAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    // Build unified payload map merging root json, payload, data, and nested payload.data
    final Map<String, dynamic> combinedPayload = {};
    combinedPayload.addAll(json);

    if (json['payload'] is Map<String, dynamic>) {
      combinedPayload.addAll(json['payload'] as Map<String, dynamic>);
    }
    if (json['data'] is Map<String, dynamic>) {
      combinedPayload.addAll(json['data'] as Map<String, dynamic>);
    }
    if (json['payload'] is Map<String, dynamic> &&
        json['payload']['data'] is Map<String, dynamic>) {
      combinedPayload.addAll(json['payload']['data'] as Map<String, dynamic>);
    }

    final type = json['type']?.toString().trim() ??
        combinedPayload['type']?.toString().trim() ??
        '';

    // Extract title
    String title = 'Notification';
    final t = combinedPayload['title']?.toString().trim();
    if (t != null && t.isNotEmpty) {
      title = t;
    }

    if (title == 'Notification') {
      if (type.toLowerCase() == 'new_message') {
        title = 'New Message';
      } else if (type == 'p2p_meeting_accepted') {
        title = 'Meeting Accepted';
      } else if (type == 'p2p_meeting_rejected') {
        title = 'Meeting Rejected';
      } else if (type == 'p2p_meeting_request') {
        title = 'Meeting Request';
      } else if (type.isNotEmpty) {
        title = type
            .split('_')
            .map((word) => word.isEmpty
                ? ''
                : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
            .join(' ');
      }
    }

    // Extract body
    String body = combinedPayload['body']?.toString().trim() ?? '';

    if (body.isEmpty) {
      if (type == 'p2p_meeting_accepted') {
        body = 'Your meeting request has been accepted.';
      }
      if (type == 'p2p_meeting_rejected') {
        body = 'Your meeting request has been rejected.';
      }
      if (type == 'p2p_meeting_request') {
        body = 'You have a new meeting request.';
      }
    }

    // Special body for message
    if (type.toLowerCase() == 'new_message') {
      final sender = combinedPayload['sender'];
      final senderName = (sender is Map<String, dynamic>)
          ? sender['display_name']?.toString().trim() ?? 'Someone'
          : 'Someone';
      final messageText = combinedPayload['preview']?.toString().trim() ?? '';
      if (messageText.isNotEmpty) {
        body = 'From: $senderName\n$messageText';
      } else {
        body = 'From: $senderName';
      }
    }

    return NotificationModel(
      id: json['id']?.toString() ?? '',
      type: type,
      title: title,
      body: body,
      createdAt:
          json['created_at']?.toString() ?? json['createdAt']?.toString(),
      payload: combinedPayload,
      isRead: json['read_at'] != null ||
          json['is_read'] == true ||
          json['readAt'] != null,
      readAt: json['read_at']?.toString() ?? json['readAt']?.toString(),
    );
  }
}
