import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/chat_widgets/message_bubble.dart';

class MessageListView extends StatelessWidget {
  final List<ChatMessage> messages;
  final bool isLoading;
  final String? error;
  final ScrollController scrollController;
  final String? currentUserId;
  final String? otherUserId;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;
  final String? firstUnreadMessageId;
  final int unreadCount;
  final Map<String, GlobalKey> messageKeys;
  final ChatService chatService;
  final Function(String messageId) onLongPress;
  final Function(String messageId) onTap;
  final Function(String messageId) onSelectionTap;
  final Function(String url, String name) onShowFullScreenImage;
  final Function(String url) onPlayVideo;

  const MessageListView({
    super.key,
    required this.messages,
    required this.isLoading,
    this.error,
    required this.scrollController,
    this.currentUserId,
    this.otherUserId,
    required this.isSelectionMode,
    required this.selectedMessageIds,
    this.firstUnreadMessageId,
    required this.unreadCount,
    required this.messageKeys,
    required this.chatService,
    required this.onLongPress,
    required this.onTap,
    required this.onSelectionTap,
    required this.onShowFullScreenImage,
    required this.onPlayVideo,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoading();
    }

    if (error != null) {
      return _buildError();
    }

    if (messages.isEmpty) {
      return _buildEmpty();
    }

    return ListView.builder(
      reverse: true,
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];
        final isMine = msg.senderId == currentUserId;
        final isSelected = selectedMessageIds.contains(msg.id);
        final isFirstUnread = firstUnreadMessageId != null && msg.id == firstUnreadMessageId;
        
        final key = messageKeys[msg.id] ??= GlobalKey();

        return KeyedSubtree(
          key: key,
          child: MessageBubble(
            message: msg,
            isMine: isMine,
            isSelectionMode: isSelectionMode,
            isSelected: isSelected,
            isFirstUnread: isFirstUnread,
            unreadCount: unreadCount,
            onLongPress: () => onLongPress(msg.id),
            onTap: () => onTap(msg.id),
            onSelectionTap: () => onSelectionTap(msg.id),
            chatService: chatService,
            onShowFullScreenImage: onShowFullScreenImage,
            onPlayVideo: onPlayVideo,
          ),
        );
      },
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Loading messages',
            style: AppTypography.body.withColor(const Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 44,
            color: AppColor.error.withOpacity(0.7),
          ),
          const SizedBox(height: 16),
          Text(
            'Couldn’t load messages',
            style: AppTypography.body.withColor(const Color(0xFF64748B)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.forum_outlined,
            size: 56,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 20),
          Text(
            'Say hi and start the conversation',
            style: AppTypography.titleSmall.medium.withColor(const Color(0xFF64748B)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
