import 'package:unity/constants/notification_catalog.dart';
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

    String type = json['type']?.toString().trim() ??
        combinedPayload['type']?.toString().trim() ??
        '';

    if (type.isEmpty) {
      type = combinedPayload['notification_type']?.toString().trim() ??
          combinedPayload['mailable']?.toString().trim() ??
          combinedPayload['activity_type']?.toString().trim() ??
          combinedPayload['action']?.toString().trim() ??
          '';
    }

    // Try matching catalog item for accurate default title/body/icon
    final catalogMatch = NotificationCatalog.findMatch(combinedPayload);

    // Extract title
    String title = 'Notification';
    final t = combinedPayload['title']?.toString().trim() ??
        combinedPayload['subject']?.toString().trim();
    if (t != null && t.isNotEmpty) {
      title = t;
    } else if (catalogMatch != null) {
      title = catalogMatch.title;
    }

    if (title == 'Notification') {
      if (type.toLowerCase() == 'new_message' || type.toLowerCase() == 'chat_message') {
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
    String body = combinedPayload['body']?.toString().trim() ??
        combinedPayload['message']?.toString().trim() ??
        '';

    if (body.isEmpty) {
      if (catalogMatch != null) {
        body = catalogMatch.defaultBody;
      } else if (type == 'p2p_meeting_accepted') {
        body = 'Your meeting request has been accepted.';
      } else if (type == 'p2p_meeting_rejected') {
        body = 'Your meeting request has been rejected.';
      } else if (type == 'p2p_meeting_request') {
        body = 'You have a new meeting request.';
      }
    }

    // Special body for message
    if (type.toLowerCase() == 'new_message' ||
        type.toLowerCase() == 'chat_message' ||
        type.toLowerCase() == 'circle_chat_message') {
      final sender = combinedPayload['sender'];
      final senderName = (sender is Map<String, dynamic>)
          ? sender['display_name']?.toString().trim() ?? 'Someone'
          : combinedPayload['sender_name']?.toString().trim() ?? 'Someone';
      final messageText = combinedPayload['preview']?.toString().trim() ??
          combinedPayload['preview_text']?.toString().trim() ??
          combinedPayload['message']?.toString().trim() ??
          '';
      if (messageText.isNotEmpty) {
        body = '$senderName: $messageText';
      } else {
        body = 'New message from $senderName';
      }
    }

    // Interpolate template placeholders like {{circle_name}}, {{user_name}}, etc.
    title = _interpolateVariables(title, combinedPayload);
    body = _interpolateVariables(body, combinedPayload);

    return NotificationModel(
      id: json['id']?.toString() ??
          json['notification_id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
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

  static String _interpolateVariables(String template, Map<String, dynamic> data) {
    var result = template;
    data.forEach((key, value) {
      if (value != null && value is! Map && value is! List) {
        result = result.replaceAll('{{$key}}', value.toString());
      }
    });
    return result;
  }
}
