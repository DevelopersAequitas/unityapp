import 'dart:io';
import '../../../../core/services/deep_link_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../../group_meetings/presentation/widgets/group_meeting_invite_card.dart';
import 'chat_attachment_viewer.dart';
import 'chat_audio_player.dart';
import 'quoted_message_bubble.dart';

class ChatBubbleItem extends StatelessWidget {
  final ChatMessageEntity message;
  final VoidCallback? onLongPress;
  final ValueChanged<String>? onReactionTap;
  final bool showSenderName;
  final bool isLeadership;
  final bool isDirect;

  const ChatBubbleItem({
    super.key,
    required this.message,
    this.onLongPress,
    this.onReactionTap,
    this.showSenderName = false,
    this.isLeadership = false,
    this.isDirect = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;
    final invite = isDirect && message.content.startsWith('Group Discussion • ')
        ? RegExp(r'\npeersunity://peers-talk/room/([a-zA-Z0-9_-]+)$')
            .firstMatch(message.content)
        : null;
    final groupMeetingInvite = isDirect
        ? GroupMeetingInvite.tryParse(message.content)
        : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasReactions = message.reactions.isNotEmpty;

    final bubbleBg = isMine
        ? (isDark ? const Color(0xFF1E3A8A) : const Color(0xFFE0E7FF))
        : (isDark ? AppColor.darkSurfaceSubtle : Colors.white);

    final textColor = isMine
        ? (isDark ? Colors.white : const Color(0xFF1E293B))
        : (isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          margin: EdgeInsets.only(
            left: 12,
            right: 12,
            top: 3,
            bottom: hasReactions ? 14 : 3,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                  minWidth: hasReactions ? 72 : 0,
                ),
                decoration: BoxDecoration(
                  color: bubbleBg,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(isMine ? 14 : 2),
                    bottomRight: Radius.circular(isMine ? 2 : 14),
                  ),
                  border: Border.all(
                    color: isMine
                        ? Colors.transparent
                        : (isDark ? AppColor.darkBorder : AppColor.lightBorder),
                  ),
                ),
                padding: EdgeInsets.only(
                  left: 12,
                  right: 12,
                  top: 8,
                  bottom: hasReactions ? 10 : 8,
                ),
                child: Column(
                  crossAxisAlignment: isMine
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isMine && showSenderName && message.sender != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          message.sender!.displayName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isLeadership
                                ? AppColor.warning
                                : AppColor.primaryBlue,
                          ),
                        ),
                      ),
                    if (message.replyToMessage != null)
                      QuotedMessageBubble(
                        replyMessage: message.replyToMessage!,
                        isMine: isMine,
                      ),
                    if (message.attachments.isNotEmpty)
                      ...message.attachments.map((att) {
                        if (att.isImage) {
                          return GestureDetector(
                            onTap: () => ChatAttachmentViewer.show(
                              context,
                              attachment: att,
                              title:
                                  message.sender?.displayName ?? 'Image View',
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              constraints: const BoxConstraints(maxHeight: 220),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: att.url.startsWith('http')
                                    ? CachedNetworkImage(
                                        imageUrl: att.url,
                                        fit: BoxFit.cover,
                                        placeholder: (context, url) =>
                                            Container(
                                              height: 140,
                                              color: Colors.black12,
                                              child: const Center(
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color:
                                                          AppColor.primaryBlue,
                                                    ),
                                              ),
                                            ),
                                        errorWidget:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                                  Icons.broken_image_rounded,
                                                  size: 40,
                                                ),
                                      )
                                    : Image.file(
                                        File(att.url),
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                                  Icons.broken_image_rounded,
                                                  size: 40,
                                                ),
                                      ),
                              ),
                            ),
                          );
                        }
                        if (att.isAudio) {
                          return ChatAudioPlayer(
                            audioUrl: att.url,
                            isMine: isMine,
                          );
                        }
                        if (att.isVideo) {
                          return GestureDetector(
                            onTap: () => ChatAttachmentViewer.show(
                              context,
                              attachment: att,
                              title:
                                  message.sender?.displayName ?? 'Video View',
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: Colors.white,
                                  size: 44,
                                ),
                              ),
                            ),
                          );
                        }
                        return GestureDetector(
                          onTap: () => ChatAttachmentViewer.show(
                            context,
                            attachment: att,
                            title: message.sender?.displayName ?? 'Attachment',
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isMine
                                  ? Colors.black.withValues(alpha: 0.08)
                                  : (isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : const Color(0xFFF1F5F9)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.insert_drive_file_rounded,
                                  size: 18,
                                  color: AppColor.primaryBlue,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    att.fileName ?? 'Attachment File',
                                    style: AppTypography.bodySmall.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.download_rounded, size: 16),
                              ],
                            ),
                          ),
                        );
                      }),
                    // Show text content only when it's a real caption — not the
                    // auto-generated placeholder ("Photo", "Video", "Voice note", etc.)
                    // that is set when sending media with no caption.
                    if (groupMeetingInvite != null)
                      GroupMeetingInviteCard(
                        invite: groupMeetingInvite,
                        textColor: textColor,
                      )
                    else if (message.content.isNotEmpty &&
                        _shouldShowCaption(message))
                      Padding(
                        padding: message.attachments.isNotEmpty
                            ? const EdgeInsets.only(top: 2)
                            : EdgeInsets.zero,
                        child: Text(
                          invite == null
                              ? message.content
                              : message.content.substring(0, invite.start),
                          style: AppTypography.bodyLarge.copyWith(
                            color: textColor,
                            height: 1.35,
                          ),
                        ),
                      ),
                    if (invite != null)
                      TextButton.icon(
                        onPressed: () => DeepLinkService.instance
                            .routePeersTalkLink(roomId: invite.group(1)),
                        icon: const Icon(Icons.forum_outlined),
                        label: const Text('View discussion'),
                        style: TextButton.styleFrom(foregroundColor: textColor),
                      ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          AppDateFormatter.formatChatTime(message.createdAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: isMine
                                ? (isDark
                                      ? Colors.white.withValues(alpha: 0.7)
                                      : AppColor.lightTextSecondary)
                                : (isDark
                                      ? AppColor.darkTextSecondary
                                      : AppColor.lightTextSecondary),
                          ),
                        ),
                        if (isMine) ...[
                          const SizedBox(width: 4),
                          Icon(
                            (message.isRead || message.readCount > 0)
                                ? Icons.done_all_rounded
                                : Icons.done_rounded,
                            size: 14,
                            color: (message.isRead || message.readCount > 0)
                                ? (isDark
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFF0284C7))
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.6)
                                      : AppColor.lightTextTertiary),
                          ),
                        ],
                      ],
                    ),
                    if (hasReactions) const SizedBox(height: 6),
                  ],
                ),
              ),
              if (hasReactions)
                Positioned(
                  bottom: -10,
                  left: 8,
                  child: _buildReactionsBadge(context, isDark, isMine),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReactionsBadge(BuildContext context, bool isDark, bool isMine) {
    final grouped = message.groupedReactions;
    if (grouped.isEmpty) return const SizedBox.shrink();

    final hasMyReaction = message.myReactionEmoji != null;
    final totalCount = message.reactions.length;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        if (onReactionTap != null) {
          onReactionTap!(message.myReactionEmoji ?? grouped.keys.first);
        } else if (onLongPress != null) {
          onLongPress!();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasMyReaction
                ? AppColor.primaryBlue.withValues(alpha: 0.6)
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
            width: hasMyReaction ? 1.2 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
              blurRadius: 4,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...grouped.keys
                .take(3)
                .map(
                  (emoji) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Text(emoji, style: const TextStyle(fontSize: 12)),
                  ),
                ),
            if (totalCount > 1) ...[
              const SizedBox(width: 3),
              Text(
                '$totalCount',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: hasMyReaction
                      ? AppColor.primaryBlue
                      : (isDark ? Colors.white70 : const Color(0xFF475569)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Returns false when the content is just an auto-generated placeholder
  /// label sent alongside a media attachment ("Photo", "Video", "Voice note",
  /// "Attachment"). Returns true for real user-typed captions.
  static const _mediaCaptions = {'photo', 'video', 'voice note', 'attachment'};

  bool _shouldShowCaption(ChatMessageEntity msg) {
    if (msg.attachments.isEmpty) return true;
    final hasMedia = msg.attachments.any(
      (a) => a.isImage || a.isVideo || a.isAudio,
    );
    if (!hasMedia) return true;
    // Hide if the content is exactly one of the auto-generated labels
    return !_mediaCaptions.contains(msg.content.trim().toLowerCase());
  }
}
