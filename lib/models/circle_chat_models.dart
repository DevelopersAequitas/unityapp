import 'package:intl/intl.dart';
import 'package:unity/utils/media_url_utils.dart';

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
    final attachmentObj = json['attachment'];
    String? attachment;
    if (attachmentObj is Map) {
      attachment = attachmentObj['url']?.toString();
    } else {
      attachment = attachmentObj?.toString();
    }

    // Resolve attachment path to full URL
    attachment = MediaUrlUtils.resolveMediaUrl(attachment);

    var messageType = json['message_type']?.toString() ?? 'text';
    final messageText =
        json['message_text']?.toString() ??
        json['content']?.toString() ??
        json['message']?.toString() ??
        '';

    // If it's a generic type but has an attachment, try to be more specific
    if ((messageType == 'text' || messageType.isEmpty) &&
        (attachment.isNotEmpty)) {
      final ext = attachment.split('.').last.toLowerCase().split('?').first;
      if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
        messageType = 'image';
      } else if (['mp4', 'mov', 'avi', 'webm'].contains(ext)) {
        messageType = 'video';
      } else if (['m4a', 'mp3', 'wav', 'aac', 'opus'].contains(ext)){
        messageType = 'voice';
      }
    }

    return CircleChatMessage(
      id: json['id']?.toString() ?? '',
      circleId: json['circle_id']?.toString() ?? '',
      messageType: messageType,
      messageText: messageText,
      attachment: attachment.isEmpty ? null : attachment,
      replyToMessage: json['reply_to_message']?.toString(),
      sender: CircleChatSender.fromJson(json['sender'] ?? {}),
      isMine:
          json['is_mine'] == true ||
          json['is_mine']?.toString() == '1' ||
          json['is_me'] == true ||
          json['is_my'] == true ||
          json['is_own'] == true ||
          json['me'] == true,
      readCount: json['read_count'] is int
          ? json['read_count']
          : int.tryParse(json['read_count']?.toString() ?? '0') ?? 0,
      isReadByMe: json['is_read_by_me'] == true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  String formattedTime() {
    return DateFormat('h:mm a').format(createdAt.toLocal());
  }

  CircleChatMessage copyWith({
    String? id,
    String? circleId,
    String? messageType,
    String? messageText,
    String? attachment,
    String? replyToMessage,
    CircleChatSender? sender,
    bool? isMine,
    int? readCount,
    bool? isReadByMe,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CircleChatMessage(
      id: id ?? this.id,
      circleId: circleId ?? this.circleId,
      messageType: messageType ?? this.messageType,
      messageText: messageText ?? this.messageText,
      attachment: attachment ?? this.attachment,
      replyToMessage: replyToMessage ?? this.replyToMessage,
      sender: sender ?? this.sender,
      isMine: isMine ?? this.isMine,
      readCount: readCount ?? this.readCount,
      isReadByMe: isReadByMe ?? this.isReadByMe,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class CircleChatSender {
  final String id;
  final String name;
  final String? companyName;
  final String? profilePhotoUrl;
  final String? medalRank;

  CircleChatSender({
    required this.id,
    required this.name,
    this.companyName,
    this.profilePhotoUrl,
    this.medalRank,
  });

  factory CircleChatSender.fromJson(Map<String, dynamic> json) {
    // Handle nested user object if present
    final userData = json['user'] is Map
        ? json['user'] as Map<String, dynamic>
        : json;

    String? name;
    if (userData['name'] != null) {
      name = userData['name'].toString();
    } else if (userData['first_name'] != null) {
      name = userData['first_name'].toString();
      if (userData['last_name'] != null) {
        name += ' ${userData['last_name']}';
      }
    } else if (userData['full_name'] != null) {
      name = userData['full_name'].toString();
    } else if (userData['username'] != null) {
      name = userData['username'].toString();
    } else if (userData['display_name'] != null) {
      name = userData['display_name'].toString();
    }

    return CircleChatSender(
      id: (userData['id'] ?? json['id'] ?? '').toString(),
      name: name ?? 'User',
      companyName: (userData['company_name'] ?? json['company_name'])
          ?.toString(),
      profilePhotoUrl: MediaUrlUtils.resolveMediaUrl(
        (userData['profile_photo_url'] ??
                json['profile_photo_url'] ??
                userData['profile_photo'])
            ?.toString(),
      ),
      medalRank:
          (userData['medal_rank'] ??
                  userData['rank'] ??
                  json['medal_rank'] ??
                  json['rank'])
              ?.toString(),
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
      readCount: json['read_count'] is int
          ? json['read_count']
          : int.tryParse(json['read_count']?.toString() ?? '0') ?? 0,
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
  final String? medalRank;
  final DateTime readAt;

  CircleChatReader({
    required this.id,
    required this.name,
    this.companyName,
    this.profilePhotoUrl,
    this.medalRank,
    required this.readAt,
  });

  factory CircleChatReader.fromJson(Map<String, dynamic> json) {
    return CircleChatReader(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'User',
      companyName: json['company_name']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString(),
      medalRank: (json['medal_rank'] ?? json['rank'])?.toString(),
      readAt:
          DateTime.tryParse(json['read_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
