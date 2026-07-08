import 'package:intl/intl.dart';
import 'package:unity/utils/date_time_utils.dart';
import 'package:unity/utils/media_url_utils.dart';

class CircleChatSender {
  final String id;
  final String displayName;
  final String? profilePhotoUrl;
  final String? medal;

  CircleChatSender({
    required this.id,
    required this.displayName,
    this.profilePhotoUrl,
    this.medal,
  });

  String get name => displayName;

  factory CircleChatSender.fromJson(Map<String, dynamic> json) {
    var displayName = json['display_name']?.toString() ??
        json['name']?.toString() ??
        '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim();
    if (displayName.isEmpty) {
      displayName = 'Member';
    }
    return CircleChatSender(
      id: json['id']?.toString() ?? '',
      displayName: displayName,
      profilePhotoUrl: MediaUrlUtils.resolveMediaUrl(
        json['profile_photo_url']?.toString() ??
            json['profile_photo']?.toString(),
      ),
      medal: json['medal']?.toString() ?? json['current_medal']?.toString(),
    );
  }
}

class CircleChatMessage {
  final String id;
  final String circleId;
  final String messageType;
  final String messageText;
  final String? attachment;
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
    required this.sender,
    required this.isMine,
    required this.readCount,
    required this.isReadByMe,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CircleChatMessage.fromJson(Map<String, dynamic> json) {
    var messageType = json['message_type']?.toString() ?? 'text';
    final messageText = json['message_text']?.toString() ?? json['content']?.toString() ?? json['message']?.toString() ?? '';
    final attachmentObj = json['attachment'];
    String? attachment;
    if (attachmentObj is Map) {
      attachment = attachmentObj['url']?.toString();
    } else {
      attachment = attachmentObj?.toString();
    }

    if ((messageType == 'text' || messageType.isEmpty) && attachment != null && attachment.isNotEmpty) {
      final ext = attachment.split('.').last.toLowerCase().split('?').first;
      if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
        messageType = 'image';
      } else if (['mp4', 'mov', 'avi', 'webm'].contains(ext)) {
        messageType = 'video';
      } else if (['m4a', 'mp3', 'wav', 'aac', 'opus'].contains(ext)) {
        messageType = 'voice';
      }
    }

    return CircleChatMessage(
      id: json['id']?.toString() ?? '',
      circleId: json['circle_id']?.toString() ?? '',
      messageType: messageType,
      messageText: messageText,
      attachment: attachment != null && attachment.isEmpty ? null : attachment,
      sender: CircleChatSender.fromJson(json['sender'] ?? {}),
      isMine: json['is_mine'] == true || json['is_me'] == true || json['me'] == true,
      readCount: json['read_count'] is int ? json['read_count'] : int.tryParse(json['read_count']?.toString() ?? '0') ?? 0,
      isReadByMe: json['is_read_by_me'] == true,
      createdAt: DateTimeUtils.parseToUtc(json['created_at']?.toString()),
      updatedAt: DateTimeUtils.parseToUtc(json['updated_at']?.toString()),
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
      sender: sender ?? this.sender,
      isMine: isMine ?? this.isMine,
      readCount: readCount ?? this.readCount,
      isReadByMe: isReadByMe ?? this.isReadByMe,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class CircleChatReadDetail {
  final List<String> readBy;
  final List<String> unreadBy;

  CircleChatReadDetail({required this.readBy, required this.unreadBy});

  factory CircleChatReadDetail.fromJson(Map<String, dynamic> json) {
    return CircleChatReadDetail(
      readBy: List<String>.from(json['read_by'] ?? []),
      unreadBy: List<String>.from(json['unread_by'] ?? []),
    );
  }
}
