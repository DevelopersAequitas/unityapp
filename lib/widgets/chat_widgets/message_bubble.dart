import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/voice_message_player.dart';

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

  static const _bubbleReceived = Color(0xFFF1F5F9);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF94A3B8);
  static const _accentBlue = Color(0xFF3B82F6);

  @override
  Widget build(BuildContext context) {
    final canSelect = !message.id.startsWith('temp-');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isFirstUnread && unreadCount > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                ),
                const SizedBox(width: 8),
                Text(
                  'New messages',
                  style: AppTypography.captionSmall.withColor(_textMuted),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            mainAxisAlignment: isMine
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (isSelectionMode && canSelect)
                GestureDetector(
                  onTap: onSelectionTap,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: isSelected ? _accentBlue : _textMuted,
                      size: 24,
                    ),
                  ),
                ),
              if (!isSelectionMode && !isMine) const SizedBox(width: 4),
              Flexible(
                child: Align(
                  alignment: isMine
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: GestureDetector(
                    onLongPress: canSelect ? onLongPress : null,
                    onTap: canSelect ? onTap : null,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final maxBubbleWidth = constraints.maxWidth * 0.8;
                        final hasAttachments = message.hasAttachments;
                        final hasContent =
                            message.content.isNotEmpty &&
                            !message.content.startsWith('[Sending');

                        return Container(
                          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                          decoration: BoxDecoration(
                            color: isMine
                                ? const Color(0xFFE7FFDB)
                                : _bubbleReceived,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(isMine ? 18 : 4),
                              bottomRight: Radius.circular(isMine ? 4 : 18),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasAttachments)
                                ClipRRect(
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(18),
                                    topRight: const Radius.circular(18),
                                    bottomLeft: hasContent
                                        ? Radius.zero
                                        : Radius.circular(isMine ? 18 : 4),
                                    bottomRight: hasContent
                                        ? Radius.zero
                                        : Radius.circular(isMine ? 4 : 18),
                                  ),
                                  child: _buildAttachmentsGrid(context),
                                ),
                              Padding(
                                padding: EdgeInsets.only(
                                  left: 12,
                                  right: 12,
                                  top: hasAttachments ? 8 : 8,
                                  bottom: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (hasContent)
                                      Flexible(
                                        child: Text(
                                          message.content,
                                          style: AppTypography.body.withColor(
                                            _textPrimary,
                                          ),
                                        ),
                                      ),
                                    if (hasContent) const SizedBox(width: 6),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          message.formattedTime(),
                                          style: AppTypography.captionSmall
                                              .withColor(_textMuted),
                                        ),
                                        if (isMine) ...[
                                          const SizedBox(width: 3),
                                          _buildMessageStatusIcon(),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (isMine) const SizedBox(width: 4),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentsGrid(BuildContext context) {
    final attachments = message.attachments;
    if (attachments.isEmpty) return const SizedBox.shrink();

    if (attachments.length == 1) {
      return _buildAttachmentWidget(
        context,
        attachments.first,
        fullWidth: true,
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: attachments.map((attachment) {
        return SizedBox(
          width: 120,
          height: 120,
          child: _buildAttachmentWidget(context, attachment, fullWidth: false),
        );
      }).toList(),
    );
  }

  Widget _buildAttachmentWidget(
    BuildContext context,
    ChatAttachment attachment, {
    required bool fullWidth,
  }) {
    final url = chatService.getAttachmentUrl(attachment.url);

    if (attachment.isImage) {
      if (fullWidth) {
        return GestureDetector(
          onTap: () => onShowFullScreenImage(url, attachment.name),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.85,
            ),
            child: Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: 200,
                  color: Colors.grey.shade200,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                          : null,
                      strokeWidth: 2,
                      color: _accentBlue,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 200,
                  color: Colors.grey.shade200,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.broken_image,
                        color: Colors.grey,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        attachment.name,
                        style: AppTypography.caption.withColor(Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      } else {
        return GestureDetector(
          onTap: () => onShowFullScreenImage(url, attachment.name),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                );
              },
            ),
          ),
        );
      }
    }

    if (attachment.isVideo) {
      // Similar logic for video
      return GestureDetector(
        onTap: () => onPlayVideo(url),
        child: Container(
          width: fullWidth ? null : 120,
          height: fullWidth ? 200 : 120,
          color: Colors.black87,
          child: const Center(
            child: Icon(Icons.play_circle_fill, color: Colors.white, size: 40),
          ),
        ),
      );
    }

    if (attachment.isAudio) {
      return VoiceMessagePlayer(audioUrl: url, duration: 'Voice Note');
    }

    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.grey.shade100,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.insert_drive_file, color: _accentBlue),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              attachment.name,
              style: AppTypography.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageStatusIcon() {
    if (message.id.startsWith('temp-')) {
      return const Icon(Icons.access_time, size: 13, color: _textMuted);
    }
    return Icon(
      Icons.done_all,
      size: 14,
      color: message.isRead ? Colors.blue : _textMuted,
    );
  }
}
