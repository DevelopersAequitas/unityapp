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

  factory CircleChatSender.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
    String? fallbackName,
    String? fallbackPhoto,
    String? fallbackMedal,
  }) {
    var displayName = json['display_name']?.toString() ??
        json['displayName']?.toString() ??
        json['name']?.toString() ??
        json['full_name']?.toString() ??
        json['fullName']?.toString() ??
        (json['first_name'] != null
            ? '${json['first_name']} ${json['last_name'] ?? ''}'.trim()
            : null) ??
        json['username']?.toString() ??
        fallbackName ??
        '';
    if (displayName.isEmpty || displayName == 'null') {
      displayName = (fallbackName != null && fallbackName.isNotEmpty && fallbackName != 'null')
          ? fallbackName
          : 'Member';
    }
    final rawId = json['id']?.toString() ?? fallbackId ?? '';
    final photo = json['profile_photo_url']?.toString() ??
        json['profile_photo']?.toString() ??
        json['profilePhotoUrl']?.toString() ??
        json['avatar']?.toString() ??
        json['avatar_url']?.toString() ??
        json['avatarUrl']?.toString() ??
        json['profile_pic']?.toString() ??
        json['profilePic']?.toString() ??
        json['photo']?.toString() ??
        json['image']?.toString() ??
        fallbackPhoto;
    final medal = json['medal']?.toString() ?? json['current_medal']?.toString() ?? fallbackMedal;

    final resolvedPhoto = (photo != null && photo.trim().isNotEmpty)
        ? MediaUrlUtils.resolveMediaUrl(photo.trim())
        : null;

    return CircleChatSender(
      id: rawId,
      displayName: displayName,
      profilePhotoUrl: (resolvedPhoto != null && resolvedPhoto.isNotEmpty) ? resolvedPhoto : null,
      medal: medal,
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
    var messageType = json['message_type']?.toString() ?? json['type']?.toString() ?? 'text';
    final messageText = json['message_text']?.toString() ??
        json['content']?.toString() ??
        json['message']?.toString() ??
        json['message_body']?.toString() ??
        json['msg']?.toString() ??
        '';
    final attachmentObj = json['attachment'] ?? json['media'] ?? json['file'];
    String? attachment;
    if (attachmentObj is Map) {
      attachment = attachmentObj['url']?.toString() ?? attachmentObj['path']?.toString();
    } else {
      attachment = attachmentObj?.toString();
    }
    attachment = MediaUrlUtils.resolveMediaUrl(attachment);

    if ((messageType == 'text' || messageType.isEmpty) && attachment.isNotEmpty) {
      final ext = attachment.split('.').last.toLowerCase().split('?').first;
      if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
        messageType = 'image';
      } else if (['mp4', 'mov', 'avi', 'webm'].contains(ext)) {
        messageType = 'video';
      } else if (['m4a', 'mp3', 'wav', 'aac', 'opus'].contains(ext)) {
        messageType = 'voice';
      }
    }

    final userData = json['sender'] is Map
        ? Map<String, dynamic>.from(json['sender'] as Map)
        : (json['user'] is Map
            ? Map<String, dynamic>.from(json['user'] as Map)
            : (json['member'] is Map
                ? Map<String, dynamic>.from(json['member'] as Map)
                : (json['peer'] is Map
                    ? Map<String, dynamic>.from(json['peer'] as Map)
                    : <String, dynamic>{})));

    final fallbackSenderId = (json['sender_id'] ?? json['user_id'] ?? json['author_id'] ?? json['created_by'])?.toString();
    final fallbackName = json['sender_name']?.toString() ??
        json['senderName']?.toString() ??
        json['user_name']?.toString() ??
        json['userName']?.toString() ??
        json['peer_name']?.toString() ??
        json['peerName']?.toString() ??
        json['author_name']?.toString() ??
        json['display_name']?.toString() ??
        json['displayName']?.toString() ??
        json['name']?.toString() ??
        json['full_name']?.toString() ??
        json['fullName']?.toString() ??
        (json['first_name'] != null
            ? '${json['first_name']} ${json['last_name'] ?? ''}'.trim()
            : null) ??
        (json['sender'] is String && !json['sender'].toString().contains('-') && json['sender'].toString().length < 50
            ? json['sender'].toString()
            : null);
    final fallbackPhoto = json['sender_photo']?.toString() ??
        json['sender_avatar']?.toString() ??
        json['sender_profile_photo']?.toString() ??
        json['profile_photo_url']?.toString() ??
        json['profile_photo']?.toString() ??
        json['profilePhotoUrl']?.toString() ??
        json['avatar_url']?.toString() ??
        json['avatarUrl']?.toString() ??
        json['avatar']?.toString() ??
        json['profile_pic']?.toString() ??
        json['profilePic']?.toString() ??
        json['photo']?.toString() ??
        json['image']?.toString();
    final fallbackMedal = json['sender_medal']?.toString() ?? json['medal']?.toString();

    final sender = CircleChatSender.fromJson(
      userData,
      fallbackId: fallbackSenderId,
      fallbackName: fallbackName,
      fallbackPhoto: fallbackPhoto,
      fallbackMedal: fallbackMedal,
    );

    final isMine = json['is_mine'] == true ||
        json['is_mine'] == 1 ||
        json['is_mine']?.toString() == '1' ||
        json['is_mine']?.toString().toLowerCase() == 'true' ||
        json['is_me'] == true ||
        json['is_me'] == 1 ||
        json['is_me']?.toString() == '1' ||
        json['me'] == true;

    final readCount = json['read_count'] is int
        ? json['read_count'] as int
        : int.tryParse(json['read_count']?.toString() ?? '0') ?? 0;

    return CircleChatMessage(
      id: json['id']?.toString() ?? '',
      circleId: json['circle_id']?.toString() ?? '',
      messageType: messageType,
      messageText: messageText,
      attachment: attachment.isEmpty ? null : attachment,
      sender: sender,
      isMine: isMine,
      readCount: readCount,
      isReadByMe: json['is_read_by_me'] == true || json['is_read'] == true,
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
