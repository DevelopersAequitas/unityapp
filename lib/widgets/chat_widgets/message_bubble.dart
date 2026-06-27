import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/shared_widgets/unified_chat_bubble.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isFirstUnread;
  final int unreadCount;
  final VoidCallback onLongPress;
  final VoidCallback onTap;
  final VoidCallback onSelectionTap;
  final ChatService chatService;
  final Function(String url, String name) onShowFullScreenImage;
  final Function(String url) onPlayVideo;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.isSelectionMode,
    required this.isSelected,
    required this.isFirstUnread,
    required this.unreadCount,
    required this.onLongPress,
    required this.onTap,
    required this.onSelectionTap,
    required this.chatService,
    required this.onShowFullScreenImage,
    required this.onPlayVideo,
  });

  @override
  Widget build(BuildContext context) {
    // Map attachments
    final List<UnifiedAttachment> unifiedAttachments = message.attachments.map((a) {
      ChatAttachmentType type = ChatAttachmentType.file;
      if (a.isImage) {
        type = ChatAttachmentType.image;
      } else if (a.isVideo) {
        type = ChatAttachmentType.video;
      } else if (a.isAudio) {
        type = ChatAttachmentType.voice;
      }
      
      return UnifiedAttachment(
        url: chatService.getAttachmentUrl(a.url),
        name: a.name,
        type: type,
      );
    }).toList();

    return UnifiedChatBubble(
      id: message.id,
      content: message.content,
      time: message.formattedTime(),
      isMine: isMine,
      isRead: message.isRead,
      attachments: unifiedAttachments,
      isSelectionMode: isSelectionMode,
      isSelected: isSelected,
      onLongPress: onLongPress,
      onTap: onTap,
      onSelectionTap: onSelectionTap,
      onShowFullScreenImage: onShowFullScreenImage,
      onPlayVideo: onPlayVideo,
    );
  }
}
