import 'package:intl/intl.dart';

class CircleChatMessage {
  final String id;
  final String circleId;
  final String messageType;
  final String messageText;
  final String? attachment;
  final String? replyToMessage;
  final CircleChatSender sender;
  final bool isMine;
  final int readCount;
  final bool isReadByMe;
  final DateTime createdAt;
  final DateTime updatedAt;

  CircleChatMessage({
    required this.id,
    required this.circleId,
    required this.messageType,
    required this.messageText,
    this.attachment,
    this.replyToMessage,
    required this.sender,
    required this.isMine,
    required this.readCount,
    required this.isReadByMe,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CircleChatMessage.fromJson(Map<String, dynamic> json) {
    return CircleChatMessage(
      id: json['id']?.toString() ?? '',
      circleId: json['circle_id']?.toString() ?? '',
      messageType: json['message_type']?.toString() ?? 'text',
      messageText: json['message_text']?.toString() ?? '',
      attachment: json['attachment']?.toString(),
      replyToMessage: json['reply_to_message']?.toString(),
      sender: CircleChatSender.fromJson(json['sender'] ?? {}),
      isMine: json['is_mine'] == true,
      readCount: json['read_count'] is int ? json['read_count'] : int.tryParse(json['read_count']?.toString() ?? '0') ?? 0,
      isReadByMe: json['is_read_by_me'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  String formattedTime() {
    return DateFormat('h:mm a').format(createdAt.toLocal());
  }
}

class CircleChatSender {
  final String id;
  final String name;
  final String? companyName;
  final String? profilePhotoUrl;

  CircleChatSender({
    required this.id,
    required this.name,
    this.companyName,
    this.profilePhotoUrl,
  });

  factory CircleChatSender.fromJson(Map<String, dynamic> json) {
    return CircleChatSender(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'User',
      companyName: json['company_name']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString(),
    );
  }
}

class CircleChatReadDetail {
  final String messageId;
  final int readCount;
  final List<CircleChatReader> readers;

  CircleChatReadDetail({
    required this.messageId,
    required this.readCount,
    required this.readers,
  });

  factory CircleChatReadDetail.fromJson(Map<String, dynamic> json) {
    return CircleChatReadDetail(
      messageId: json['message_id']?.toString() ?? '',
      readCount: json['read_count'] is int ? json['read_count'] : int.tryParse(json['read_count']?.toString() ?? '0') ?? 0,
      readers: (json['readers'] as List? ?? [])
          .map((e) => CircleChatReader.fromJson(e))
          .toList(),
    );
  }
}

class CircleChatReader {
  final String id;
  final String name;
  final String? companyName;
  final String? profilePhotoUrl;
  final DateTime readAt;

  CircleChatReader({
    required this.id,
    required this.name,
    this.companyName,
    this.profilePhotoUrl,
    required this.readAt,
  });

  factory CircleChatReader.fromJson(Map<String, dynamic> json) {
    return CircleChatReader(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'User',
      companyName: json['company_name']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString(),
      readAt: DateTime.tryParse(json['read_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
