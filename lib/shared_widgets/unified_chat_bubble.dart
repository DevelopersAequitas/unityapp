import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/widgets/rank_badge_widget.dart';
import 'package:unity/widgets/voice_message_player.dart';
import 'package:unity/widgets/user_status_avatar.dart';

enum ChatAttachmentType { image, video, voice, file }

class UnifiedAttachment {
  final String url;
  final String name;
  final ChatAttachmentType type;

  UnifiedAttachment({
    required this.url,
    required this.name,
    required this.type,
  });
}

class UnifiedChatBubble extends StatelessWidget {
  final String id;
  final String content;
  final String time;
  final bool isMine;
  final String? senderId;
  final String? senderName;
  final String? senderAvatar;
  final String? senderMedal;
  final bool isRead;
  final List<UnifiedAttachment> attachments;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onLongPress;
  final VoidCallback onTap;
  final VoidCallback onSelectionTap;
  final Function(String url, String name)? onShowFullScreenImage;
  final Function(String url)? onPlayVideo;

  final bool isLeadership;

  const UnifiedChatBubble({
    super.key,
    required this.id,
    required this.content,
    required this.time,
    required this.isMine,
    this.senderId,
    this.senderName,
    this.senderAvatar,
    this.senderMedal,
    this.isRead = false,
    this.attachments = const [],
    this.isSelectionMode = false,
    this.isSelected = false,
    required this.onLongPress,
    required this.onTap,
    required this.onSelectionTap,
    this.onShowFullScreenImage,
    this.onPlayVideo,
    this.isLeadership = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasAttachments = attachments.isNotEmpty;
    final bool hasContent = content.trim().isNotEmpty &&
        !content.startsWith('[Sending') &&
        !(hasAttachments &&
            ['[Image]', '[Video]', '[Photo]', '[File]']
                .contains(content.trim()));

    // Premium Brand styles (replacing WhatsApp style)
    final Color bubbleColor = isMine
        ? (isLeadership ? AppColor.secondary : AppColor.primary)
        : const Color(0xFFF1F3F5);

    final Color textColor = isMine ? Colors.white : AppColor.textPrimary;
    final Color timeColor = isMine ? Colors.white.withValues(alpha: 0.7) : AppColor.textSecondary;

    return GestureDetector(
      onLongPress: onLongPress,
      onTap: isSelectionMode ? onSelectionTap : onTap,
      child: Container(
        color: isSelected
            ? AppColor.primary.withValues(alpha: 0.08)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        child: Row(
          mainAxisAlignment: isMine
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Selection indicator
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 12, bottom: 8),
                child: Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColor.primary : AppColor.textTertiary,
                  size: 22,
                ),
              ),

            // Receiver Avatar (Only for others in group/circle chats)
            if (!isMine && senderAvatar != null) ...[
              _buildAvatar(),
              const SizedBox(width: 8),
            ],

            Flexible(
              child: Column(
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  // Sender Name & Rank (Only for others in group/circle chats)
                  if (!isMine && senderName != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              senderName!,
                              style: AppTypography.captionSmall.semiBold
                                  .withColor(AppColor.primary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (senderMedal != null)
                            RankBadgeWidget(
                              rank: senderMedal!,
                              size: 20,
                              padding: 4,
                            ),
                        ],
                      ),
                    ),

                  // Bubble Container
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMine ? 16 : 4),
                        bottomRight: Radius.circular(isMine ? 4 : 16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isMine ? 18 : 4),
                        bottomRight: Radius.circular(isMine ? 4 : 18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Attachments
                          if (hasAttachments) _buildAttachments(context),

                          // Text Content & Metadata
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (hasContent)
                                  Text(
                                    content,
                                    style: AppTypography.bodyMedium.withColor(
                                      textColor,
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      time,
                                      style: AppTypography.captionSmall
                                          .copyWith(
                                            fontSize: 10,
                                            color: timeColor,
                                          ),
                                    ),
                                    if (isMine) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        isRead ? Icons.done_all : Icons.done,
                                        size: 14,
                                        color: isRead
                                            ? Colors.white
                                            : Colors.white.withValues(alpha: 0.5),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    if (senderId != null) {
      return UserStatusAvatar(
        userId: senderId!,
        avatarUrl: senderAvatar ?? '',
        userName: senderName,
        size: 34,
        showRank: false,
      );
    }

    final resolvedUrl = (senderAvatar != null && senderAvatar!.isNotEmpty)
        ? MediaUrlUtils.resolveMediaUrl(senderAvatar)
        : '';
    final hasImage = resolvedUrl.isNotEmpty && resolvedUrl.startsWith('http');

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColor.backgroundDark,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        image: hasImage
            ? DecorationImage(
                image: NetworkImage(resolvedUrl),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: !hasImage
          ? Icon(Icons.person, size: 20, color: AppColor.textSecondary)
          : null,
    );
  }

  Widget _buildAttachments(BuildContext context) {
    if (attachments.length == 1) {
      return _buildSingleAttachment(context, attachments.first);
    }
    return _buildAttachmentsGrid(context);
  }

  Widget _buildSingleAttachment(
    BuildContext context,
    UnifiedAttachment attachment,
  ) {
    switch (attachment.type) {
      case ChatAttachmentType.image:
        return GestureDetector(
          onTap: () =>
              onShowFullScreenImage?.call(attachment.url, attachment.name),
          child: Image.network(
            attachment.url,
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                _buildErrorPlaceholder(attachment.name),
          ),
        );
      case ChatAttachmentType.video:
        return ChatVideoThumbnail(
          url: attachment.url,
          onTap: () => onPlayVideo?.call(attachment.url),
        );
      case ChatAttachmentType.voice:
        return VoiceMessagePlayer(
          audioUrl: attachment.url,
          duration: "Voice Note",
        );
      case ChatAttachmentType.file:
        return Container(
          padding: const EdgeInsets.all(12),
          color: Colors.black.withValues(alpha: 0.05),
          child: Row(
            children: [
              Icon(Icons.insert_drive_file, color: AppColor.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  attachment.name,
                  style: AppTypography.bodySmall.semiBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildAttachmentsGrid(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: attachments.map((attr) {
          return SizedBox(
            width: 100,
            height: 100,
            child: _buildSingleAttachment(context, attr),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildErrorPlaceholder(String name) {
    return Container(
      height: 150,
      width: double.infinity,
      color: Colors.grey.shade100,
      child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
    );
  }
}

class ChatVideoThumbnail extends StatefulWidget {
  final String url;
  final VoidCallback? onTap;

  const ChatVideoThumbnail({
    super.key,
    required this.url,
    this.onTap,
  });

  @override
  State<ChatVideoThumbnail> createState() => _ChatVideoThumbnailState();
}

class _ChatVideoThumbnailState extends State<ChatVideoThumbnail> {
  static final Map<String, VideoPlayerController> _cachedControllers = {};
  VideoPlayerController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initThumbnail();
  }

  @override
  void didUpdateWidget(covariant ChatVideoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _disposeController();
      _initThumbnail();
    }
  }

  Future<void> _initThumbnail() async {
    final url = widget.url.trim();
    if (url.isEmpty) return;

    final resolvedUrl = url.startsWith('http') ? url : MediaUrlUtils.resolveMediaUrl(url);

    if (_cachedControllers.containsKey(resolvedUrl) &&
        _cachedControllers[resolvedUrl]!.value.isInitialized) {
      _controller = _cachedControllers[resolvedUrl];
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
      return;
    }

    try {
      final isNetwork =
          resolvedUrl.startsWith('http://') || resolvedUrl.startsWith('https://');
      if (isNetwork) {
        _controller = VideoPlayerController.networkUrl(Uri.parse(resolvedUrl));
      } else {
        final filePath = resolvedUrl.replaceFirst('file://', '');
        _controller = VideoPlayerController.file(File(filePath));
      }

      await _controller!.initialize();
      if (_controller!.value.duration.inSeconds > 1) {
        await _controller!.seekTo(const Duration(seconds: 1));
      } else {
        await _controller!.seekTo(const Duration(milliseconds: 100));
      }
      await _controller!.pause();

      _cachedControllers[resolvedUrl] = _controller!;

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error initializing chat video thumbnail: $e');
    }
  }

  void _disposeController() {
    final resolvedUrl = widget.url.startsWith('http') ? widget.url : MediaUrlUtils.resolveMediaUrl(widget.url);
    if (!_cachedControllers.containsKey(resolvedUrl) && _controller != null) {
      _controller?.dispose();
    }
    _controller = null;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 190,
          width: double.infinity,
          color: Colors.black87,
          child: Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: [
              if (_isInitialized && _controller != null)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _controller!.value.size.width > 0
                        ? _controller!.value.size.width
                        : 300,
                    height: _controller!.value.size.height > 0
                        ? _controller!.value.size.height
                        : 200,
                    child: VideoPlayer(_controller!),
                  ),
                )
              else
                Container(
                  color: Colors.black26,
                  child: const Center(
                    child: Icon(
                      Icons.video_library_outlined,
                      size: 40,
                      color: Colors.white54,
                    ),
                  ),
                ),

              // Dark overlay
              Container(color: Colors.black.withValues(alpha: 0.2)),

              // Play Icon Overlay
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
