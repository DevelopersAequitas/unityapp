import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/utils/date_time_utils.dart';

class LeadershipMessageModel extends LeadershipMessage {
  const LeadershipMessageModel({
    required super.id,
    required super.circleId,
    required super.messageType,
    required super.messageText,
    super.attachment,
    required super.senderId,
    required super.senderName,
    super.senderProfilePhoto,
    required super.isMine,
    required super.createdAt,
  });

  factory LeadershipMessageModel.fromJson(Map<String, dynamic> json) {
    // Robust sender/user data extraction
    final userData = json['sender'] is Map 
        ? json['sender'] as Map<String, dynamic> 
        : (json['user'] is Map ? json['user'] as Map<String, dynamic> : {});
    
    String? name;
    if (userData['display_name'] != null) {
      name = userData['display_name'].toString();
    } else if (userData['name'] != null) {
      name = userData['name'].toString();
    } else if (userData['full_name'] != null) {
      name = userData['full_name'].toString();
    } else if (userData['first_name'] != null) {
      name = userData['first_name'].toString();
      if (userData['last_name'] != null) name += ' ${userData['last_name']}';
    } else if (userData['username'] != null) {
      name = userData['username'].toString();
    } else if (json['sender_name'] != null) {
      name = json['sender_name'].toString();
    }

    final attachmentObj = json['attachment'];
    String? attachment;
    if (attachmentObj is Map) {
      attachment = attachmentObj['url']?.toString();
    } else {
      attachment = attachmentObj?.toString();
    }
    
    attachment = MediaUrlUtils.resolveMediaUrl(attachment);
    
    var messageType = json['message_type']?.toString() ?? 'text';
    
    // Auto-detect message type from attachment if generic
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

    return LeadershipMessageModel(
      id: json['id']?.toString() ?? '',
      circleId: json['circle_id']?.toString() ?? '',
      messageType: messageType,
      messageText: json['message_text']?.toString() ?? json['content']?.toString() ?? '',
      attachment: attachment.isEmpty ? null : attachment,
      senderId: (userData['id'] ?? json['sender_id'] ?? '').toString(),
      senderName: name ?? 'User',
      senderProfilePhoto: MediaUrlUtils.resolveMediaUrl((userData['profile_photo_url'] ?? userData['profile_photo'] ?? json['sender_profile_photo'])?.toString()),
      isMine: json['is_mine'] == true || json['is_mine']?.toString() == '1' || json['is_me'] == true,
      createdAt: DateTimeUtils.parseUtcToLocal(json['created_at']?.toString()),
    );
  }
}
