import 'package:equatable/equatable.dart';

class NotificationItem extends Equatable {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? createdAt;
  final Map<String, dynamic> payload;
  final bool isRead;
  final String? readAt;

  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.createdAt,
    required this.payload,
    this.isRead = false,
    this.readAt,
  });

  NotificationItem copyWith({
    String? id,
    String? type,
    String? title,
    String? body,
    String? createdAt,
    Map<String, dynamic>? payload,
    bool? isRead,
    String? readAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      payload: payload ?? this.payload,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    body,
    createdAt,
    payload,
    isRead,
    readAt,
  ];

  bool get isMessage =>
      type.toLowerCase().contains('message') ||
      payload['notification_type']?.toString().toLowerCase().contains(
            'message',
          ) ==
          true;

  bool get isMeetingNotification {
    final notificationType =
        payload['notification_type']?.toString().trim().toLowerCase() ?? '';
    return (notificationType.contains('p2p') &&
            notificationType.contains('meeting')) ||
        notificationType.contains('meeting_request') ||
        type.toLowerCase().contains('meeting_request') ||
        type.toLowerCase().contains('p2p');
  }
}
