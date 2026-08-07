import 'package:intl/intl.dart';
import 'package:unity/utils/date_time_utils.dart';

class ChatUser {
  final String id;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? profilePhotoUrl;
  final String? city;
  final String? companyName;
  final String? designation;
  final String? category;
  final int? lifeImpactedCount;

  ChatUser({
    required this.id,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.profilePhotoUrl,
    this.city,
    this.companyName,
    this.designation,
    this.category,
    this.lifeImpactedCount,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    String? cityName;
    if (json['city'] != null) {
      if (json['city'] is Map) {
        cityName = json['city']['name']?.toString();
      } else {
        cityName = json['city']?.toString();
      }
    }

    int? lifeImpactedCount;
    final lifeImpactValue = json['life_impacted_count'] ?? json['total_life_impact'];
    if (lifeImpactValue != null) {
      if (lifeImpactValue is num) {
        lifeImpactedCount = lifeImpactValue.toInt();
      } else {
        lifeImpactedCount = int.tryParse(lifeImpactValue.toString());
      }
    }

    return ChatUser(
      id: json['id']?.toString() ?? '',
      displayName: json['display_name']?.toString() ??
          '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim(),
      firstName: json['first_name']?.toString(),
      lastName: json['last_name']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString() ??
          json['profile_photo_image']?.toString() ??
          json['profile_photo']?.toString() ??
          json['avatar']?.toString() ??
          json['avatar_url']?.toString() ??
          json['photo_url']?.toString(),
      city: cityName,
      companyName: json['company_name']?.toString() ??
          json['company']?.toString() ??
          json['business_name']?.toString(),
      designation: json['designation']?.toString(),
      category: json['category']?.toString() ??
          json['business_category']?.toString() ??
          json['level_4_category']?.toString(),
      lifeImpactedCount: lifeImpactedCount,
    );
  }

  ChatUser copyWith({
    String? id,
    String? displayName,
    String? firstName,
    String? lastName,
    String? profilePhotoUrl,
    String? city,
    String? companyName,
    String? designation,
    String? category,
    int? lifeImpactedCount,
  }) {
    return ChatUser(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      city: city ?? this.city,
      companyName: companyName ?? this.companyName,
      designation: designation ?? this.designation,
      category: category ?? this.category,
      lifeImpactedCount: lifeImpactedCount ?? this.lifeImpactedCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'first_name': firstName,
      'last_name': lastName,
      'profile_photo_url': profilePhotoUrl,
      'city': city,
      'company_name': companyName,
      'designation': designation,
      'category': category,
      'life_impacted_count': lifeImpactedCount,
    };
  }
}

class ChatAttachment {
  final String fileId;
  final String kind;
  final String name;
  final String mime;
  final int size;
  final String url;

  ChatAttachment({
    required this.fileId,
    required this.kind,
    required this.name,
    required this.mime,
    required this.size,
    required this.url,
  });

  factory ChatAttachment.fromJson(Map<String, dynamic> json) {
    return ChatAttachment(
      fileId: json['file_id']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'file',
      name: json['name']?.toString() ?? '',
      mime: json['mime']?.toString() ?? '',
      size: json['size'] is int ? json['size'] : int.tryParse(json['size']?.toString() ?? '0') ?? 0,
      url: json['url']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'file_id': fileId,
      'kind': kind,
      'name': name,
      'mime': mime,
      'size': size,
      'url': url,
    };
  }

  bool get isImage {
    if (kind == 'image' || mime.startsWith('image/')) return true;
    final ext = (name.isNotEmpty ? name : url).split('.').last.toLowerCase().split('?').first;
    return ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic'].contains(ext);
  }

  bool get isVideo {
    if (kind == 'video' || mime.startsWith('video/')) return true;
    final ext = (name.isNotEmpty ? name : url).split('.').last.toLowerCase().split('?').first;
    return ['mp4', 'mov', 'avi', 'mkv', '3gp', 'webm', 'flv'].contains(ext);
  }

  bool get isAudio {
    if (kind == 'voice' || kind == 'audio' || mime.startsWith('audio/')) return true;
    final ext = (name.isNotEmpty ? name : url).split('.').last.toLowerCase().split('?').first;
    return ['m4a', 'mp3', 'wav', 'aac', 'opus', 'ogg'].contains(ext);
  }
}

class ChatMessage {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final bool isRead;
  final DateTime createdAt;
  final ChatUser? sender;
  final List<ChatAttachment> attachments;

  ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.isRead,
    required this.createdAt,
    this.sender,
    this.attachments = const [],
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    List<ChatAttachment> attachments = [];
    if (json['attachments'] is List) {
      attachments = (json['attachments'] as List)
          .whereType<Map<String, dynamic>>()
          .map((a) => ChatAttachment.fromJson(a))
          .toList();
    }
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      chatId: json['chat_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      isRead: json['is_read'] == true || json['is_read']?.toString() == '1',
      createdAt: DateTimeUtils.parseToUtc(json['created_at']?.toString()),
      sender: json['sender'] != null ? ChatUser.fromJson(json['sender']) : null,
      attachments: attachments,
    );
  }

  String formattedTime() {
    return DateFormat('h:mm a').format(createdAt.toLocal());
  }
}

class Chat {
  final String id;
  final String user1Id;
  final String user2Id;
  final int unreadCount;
  final ChatUser? otherUser;
  final ChatMessage? lastMessage;
  final DateTime? lastMessageAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Chat({
    required this.id,
    required this.user1Id,
    required this.user2Id,
    required this.unreadCount,
    this.otherUser,
    this.lastMessage,
    this.lastMessageAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Chat.fromJson(Map<String, dynamic> json) {
    return Chat(
      id: json['id']?.toString() ?? '',
      user1Id: json['user_1_id']?.toString() ?? json['user1_id']?.toString() ?? '',
      user2Id: json['user_2_id']?.toString() ?? json['user2_id']?.toString() ?? '',
      unreadCount: json['unread_count'] is int ? json['unread_count'] : int.tryParse(json['unread_count']?.toString() ?? '0') ?? 0,
      otherUser: json['other_user'] != null ? ChatUser.fromJson(json['other_user']) : null,
      lastMessage: json['last_message'] != null ? ChatMessage.fromJson(json['last_message']) : null,
      lastMessageAt: DateTimeUtils.parseNullableToUtc(json['last_message_at']?.toString()),
      createdAt: DateTimeUtils.parseToUtc(json['created_at']?.toString()),
      updatedAt: DateTimeUtils.parseToUtc(json['updated_at']?.toString()),
    );
  }

  Chat copyWith({
    String? id,
    String? user1Id,
    String? user2Id,
    int? unreadCount,
    ChatUser? otherUser,
    ChatMessage? lastMessage,
    DateTime? lastMessageAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Chat(
      id: id ?? this.id,
      user1Id: user1Id ?? this.user1Id,
      user2Id: user2Id ?? this.user2Id,
      unreadCount: unreadCount ?? this.unreadCount,
      otherUser: otherUser ?? this.otherUser,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_1_id': user1Id,
      'user_2_id': user2Id,
      'unread_count': unreadCount,
      'other_user': otherUser?.toJson(),
      'last_message_at': lastMessageAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
