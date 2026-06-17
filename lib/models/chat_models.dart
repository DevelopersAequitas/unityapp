import 'package:intl/intl.dart';

/// Basic user information returned inside chat payloads
class ChatUser {
  final String id;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? profilePhotoUrl;

  ChatUser({
    required this.id,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.profilePhotoUrl,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    final nameVal = json['display_name']?.toString() ?? json['name']?.toString();
    final first = json['first_name']?.toString();
    final last = json['last_name']?.toString();

    String derivedDisplayName = '';
    if (nameVal != null && nameVal.trim().isNotEmpty) {
      derivedDisplayName = nameVal.trim();
    } else {
      derivedDisplayName = '${first ?? ''} ${last ?? ''}'.trim();
    }
    if (derivedDisplayName.isEmpty) {
      derivedDisplayName = 'User';
    }

    return ChatUser(
      id: json['id']?.toString() ?? '',
      displayName: derivedDisplayName,
      firstName: first ?? nameVal?.split(' ').first ?? 'User',
      lastName: last,
      profilePhotoUrl: json['profile_photo_url']?.toString() ??
          json['avatar']?.toString() ??
          json['avatar_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'first_name': firstName,
      'last_name': lastName,
      'profile_photo_url': profilePhotoUrl,
    };
  }
}

bool _parseIsRead(dynamic value) {
  if (value is bool) return value;
  if (value is int) return value != 0;
  final s = value?.toString().toLowerCase();
  if (s == null) return false;
  return s == 'true' || s == '1';
}

class BackendTimeDetector {
  static bool? _isUtc;

  static void registerSample(DateTime localParsed, DateTime utcParsed) {
    if (_isUtc != null) return;
    final now = DateTime.now();

    final localDiff = now.difference(localParsed).abs();
    final utcDiff = now.difference(utcParsed).abs();

    if (localDiff.inMinutes < 60 || utcDiff.inMinutes < 60) {
      if (utcDiff < localDiff - const Duration(minutes: 15)) {
        _isUtc = true;
      } else if (localDiff < utcDiff - const Duration(minutes: 15)) {
        _isUtc = false;
      }
    }
  }

  static bool get isUtc => _isUtc ?? true;
}

DateTime _parseDateTime(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(
      value > 1000000000000 ? value : value * 1000,
    ).toLocal();
  }
  final s = value.toString().trim();
  if (s.isEmpty) return DateTime.now();

  String normalized = s;
  if (normalized.contains(' ')) {
    normalized = normalized.replaceFirst(' ', 'T');
  }

  if (normalized.contains('Z') ||
      normalized.contains('+') ||
      RegExp(r'-\d{2}:?\d{2}$').hasMatch(normalized)) {
    final parsed = DateTime.tryParse(normalized);
    if (parsed != null) {
      final local = parsed.toLocal();
      return local;
    }
    return DateTime.now();
  }

  final asLocal = DateTime.tryParse(normalized) ?? DateTime.now();
  final asUtc =
      DateTime.tryParse('${normalized}Z')?.toLocal() ?? DateTime.now();

  BackendTimeDetector.registerSample(asLocal, asUtc);

  if (BackendTimeDetector._isUtc == true) {
    return asUtc;
  } else if (BackendTimeDetector._isUtc == false) {
    return asLocal;
  }

  final now = DateTime.now();
  if (asUtc.isAfter(now.add(const Duration(minutes: 2)))) {
    BackendTimeDetector._isUtc = false;
    return asLocal;
  }

  return asUtc;
}

DateTime? _parseDateTimeNullable(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  if (s.isEmpty) return null;
  return _parseDateTime(value);
}

/// Attachment model for chat messages (images, videos, files)
class ChatAttachment {
  final String fileId;
  final String kind; // 'image', 'video', 'file'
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
      fileId: json['file_id']?.toString() ?? json['id']?.toString() ?? '',
      kind:
          json['kind']?.toString() ??
          json['message_type']?.toString() ??
          'file',
      name: json['name']?.toString() ?? json['file_name']?.toString() ?? '',
      mime: json['mime']?.toString() ?? json['mime_type']?.toString() ?? '',
      size: json['size'] is int
          ? json['size']
          : int.tryParse(json['size']?.toString() ?? '0') ?? 0,
      url: json['url']?.toString() ?? json['file_url']?.toString() ?? '',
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

  /// Check if this attachment is an image
  bool get isImage => kind == 'image' || mime.startsWith('image/');

  /// Check if this attachment is a video
  bool get isVideo {
    final lowerName = name.toLowerCase();
    if (lowerName.endsWith('.m4a') ||
        lowerName.endsWith('.mp3') ||
        lowerName.endsWith('.wav') ||
        lowerName.endsWith('.aac') ||
        lowerName.endsWith('.ogg')) {
      return false;
    }
    return kind == 'video' || mime.startsWith('video/');
  }

  /// Check if this attachment is audio or voice note
  bool get isAudio {
    final lowerName = name.toLowerCase();
    if (lowerName.endsWith('.m4a') ||
        lowerName.endsWith('.mp3') ||
        lowerName.endsWith('.wav') ||
        lowerName.endsWith('.aac') ||
        lowerName.endsWith('.ogg')) {
      return true;
    }
    return kind == 'voice' || mime.startsWith('audio/');
  }
}

/// Single chat message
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
    } else if (json['attachment'] != null) {
      if (json['attachment'] is Map<String, dynamic>) {
        attachments = [
          ChatAttachment.fromJson(json['attachment'] as Map<String, dynamic>),
        ];
      }
    }

    return ChatMessage(
      id: json['id']?.toString() ?? '',
      chatId:
          json['chat_id']?.toString() ?? json['circle_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ??
          json['user_id']?.toString() ??
          (json['sender'] is Map ? json['sender']['id']?.toString() : null) ??
          '',
      content:
          json['content']?.toString() ?? json['message_text']?.toString() ?? '',
      isRead: _parseIsRead(json['is_read']),
      createdAt: _parseDateTime(json['created_at']),
      sender: json['sender'] is Map<String, dynamic>
          ? ChatUser.fromJson(json['sender'] as Map<String, dynamic>)
          : null,
      attachments: attachments,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'content': content,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
      'sender': sender?.toJson(),
      'attachments': attachments.map((a) => a.toJson()).toList(),
    };
  }

  /// Check if message has any attachments
  bool get hasAttachments => attachments.isNotEmpty;

  /// Check if message has image attachments
  bool get hasImages => attachments.any((a) => a.isImage);

  /// Check if message has video attachments
  bool get hasVideos => attachments.any((a) => a.isVideo);

  /// Returns time in 12‑hour format with am/pm (e.g. 1:38 PM).
  String formattedTime() {
    return DateFormat('h:mm a').format(createdAt.toLocal());
  }
}

/// Chat metadata returned from create-chat endpoint
class Chat {
  final String id;
  final String user1Id;
  final String user2Id;
  final DateTime? lastMessageAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ChatUser? otherUser;
  final ChatMessage? lastMessage;
  final int unreadCount;

  Chat({
    required this.id,
    required this.user1Id,
    required this.user2Id,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessageAt,
    this.otherUser,
    this.lastMessage,
    this.unreadCount = 0,
  });

  factory Chat.fromJson(Map<String, dynamic> json) {
    return Chat(
      id: json['id']?.toString() ?? '',
      user1Id: json['user1_id']?.toString() ?? '',
      user2Id: json['user2_id']?.toString() ?? '',
      lastMessageAt: _parseDateTimeNullable(json['last_message_at']),
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
      otherUser: json['other_user'] is Map<String, dynamic>
          ? ChatUser.fromJson(json['other_user'] as Map<String, dynamic>)
          : null,
      lastMessage: json['last_message'] is Map<String, dynamic>
          ? ChatMessage.fromJson(json['last_message'] as Map<String, dynamic>)
          : null,
      unreadCount: json['unread_count'] is int
          ? json['unread_count'] as int
          : int.tryParse(json['unread_count']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user1_id': user1Id,
      'user2_id': user2Id,
      'last_message_at': lastMessageAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'other_user': otherUser?.toJson(),
      'last_message': lastMessage?.toJson(),
      'unread_count': unreadCount,
    };
  }
}
