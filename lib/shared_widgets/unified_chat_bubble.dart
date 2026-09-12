import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:unity/services/members_cache_service.dart';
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
  final bool showSenderName;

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
    this.showSenderName = false,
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

    final double maxBubbleWidth = MediaQuery.of(context).size.width * 0.78;
    const double horizontalPadding = 30.0;
    final double maxContentWidth = maxBubbleWidth - horizontalPadding;

    final bool shouldShowName = (showSenderName || !isMine) &&
        senderName != null &&
        senderName!.trim().isNotEmpty;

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

            // Receiver Avatar (For others when header name/avatar is not shown)
            if (!isMine && !shouldShowName && (senderAvatar != null || senderId != null || (senderName != null && senderName!.trim().isNotEmpty))) ...[
              _buildAvatar(),
              const SizedBox(width: 8),
            ],

            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  // Bubble Container
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: maxBubbleWidth,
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
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMine ? 16 : 4),
                        bottomRight: Radius.circular(isMine ? 4 : 16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Peer Name, Avatar & Rank Header (For group/circle chats)
                          if (shouldShowName)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _buildHeaderAvatar(),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      senderName!.trim(),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isMine
                                            ? Colors.white.withValues(alpha: 0.95)
                                            : _getSenderColor(senderId ?? senderName!),
                                        letterSpacing: 0.1,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (senderMedal != null && senderMedal!.trim().isNotEmpty) ...[
                                    const SizedBox(width: 5),
                                    RankBadgeWidget(
                                      rank: senderMedal!,
                                      size: 16,
                                      padding: 2,
                                    ),
                                  ],
                                ],
                              ),
                            ),

                          // Attachments
                          if (hasAttachments) _buildAttachments(context),

                          // Text Content & Metadata
                          Padding(
                            padding: EdgeInsets.only(
                              left: 14,
                              right: 14,
                              top: (shouldShowName && !hasAttachments)
                                  ? 2
                                  : 10,
                              bottom: 8,
                            ),
                            child: _buildTextAndMeta(
                              context,
                              textColor,
                              timeColor,
                              maxContentWidth,
                              hasAttachments,
                              hasContent,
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

  Widget _buildTimeAndStatus(Color timeColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          time,
          style: AppTypography.captionSmall.copyWith(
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
    );
  }

  Widget _buildTextAndMeta(
    BuildContext context,
    Color textColor,
    Color timeColor,
    double maxContentWidth,
    bool hasAttachments,
    bool hasContent,
  ) {
    if (!hasContent && !hasAttachments) {
      return _buildTimeAndStatus(timeColor);
    }

    if (hasAttachments) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (hasContent)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                content,
                style: AppTypography.bodyMedium.withColor(textColor),
              ),
            ),
          const SizedBox(height: 4),
          _buildTimeAndStatus(timeColor),
        ],
      );
    }

    final TextDirection direction = Directionality.of(context);

    // Measure time and status width
    final timeSpan = TextSpan(
      text: time,
      style: AppTypography.captionSmall.copyWith(
        fontSize: 10,
        color: timeColor,
      ),
    );
    final timePainter = TextPainter(
      text: timeSpan,
      textDirection: direction,
      maxLines: 1,
    )..layout();

    final double timeWidgetWidth = timePainter.width + (isMine ? 20.0 : 0.0);
    const double spacing = 8.0;
    final double timeReservedWidth = timeWidgetWidth + spacing;

    // Check if the content fits entirely on a single line with the timestamp.
    final textStyle = AppTypography.bodyMedium.withColor(textColor);
    final textPainter = TextPainter(
      text: TextSpan(text: content, style: textStyle),
      textDirection: direction,
      maxLines: 1,
    )..layout();

    // Only render single-line row if:
    // 1. Content has NO explicit newlines.
    // 2. The single line text did not exceed 1 line.
    // 3. Text + time + a generous 16px safety buffer fits within maxContentWidth.
    final bool fitsOnSingleLine = !content.contains('\n') &&
        !textPainter.didExceedMaxLines &&
        (textPainter.width + timeReservedWidth + 16.0 <= maxContentWidth);

    if (fitsOnSingleLine) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            content,
            style: textStyle,
          ),
          const SizedBox(width: spacing),
          Padding(
            padding: const EdgeInsets.only(bottom: 1),
            child: _buildTimeAndStatus(timeColor),
          ),
        ],
      );
    }

    // Multi-line / long message:
    // Text wraps naturally by whole words without any artificial width boxing.
    // Entire words are always kept intact and wrapped cleanly to the next line.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          content,
          style: textStyle,
          textAlign: TextAlign.start,
          softWrap: true,
        ),
        const SizedBox(height: 4),
        _buildTimeAndStatus(timeColor),
      ],
    );
  }

  Color _getSenderColor(String key) {
    const colors = [
      Color(0xFF6C5CE7), // Indigo / Purple
      Color(0xFF00B894), // Teal / Emerald
      Color(0xFFE17055), // Coral / Orange
      Color(0xFF0984E3), // Sky Blue
      Color(0xFFE84393), // Rose Pink
      Color(0xFFD63031), // Crimson Red
      Color(0xFF2E86DE), // Deep Blue
      Color(0xFF10AC84), // Mint Green
    ];
    int hash = 0;
    for (int i = 0; i < key.length; i++) {
      hash = key.codeUnitAt(i) + ((hash << 5) - hash);
    }
    return colors[hash.abs() % colors.length];
  }

  Widget _buildHeaderAvatar() {
    String? avatarUrl = senderAvatar?.trim();
    if (avatarUrl == null || avatarUrl.isEmpty) {
      if (isMine) {
        avatarUrl = MembersCacheService.instance.currentUserAvatarUrl;
      } else if (senderId != null && senderId!.isNotEmpty) {
        final cached = MembersCacheService.instance.getMemberById(senderId!);
        avatarUrl = cached?['profile_photo_url']?.toString() ??
            cached?['profile_photo']?.toString() ??
            cached?['profilePhotoUrl']?.toString() ??
            cached?['avatar']?.toString() ??
            cached?['avatar_url']?.toString() ??
            cached?['avatarUrl']?.toString() ??
            cached?['profile_pic']?.toString() ??
            cached?['profilePic']?.toString() ??
            cached?['photo']?.toString() ??
            cached?['image']?.toString();
      }
    }

    final resolvedUrl = (avatarUrl != null && avatarUrl.isNotEmpty)
        ? MediaUrlUtils.resolveMediaUrl(avatarUrl)
        : '';
    final bool hasValidImage = resolvedUrl.isNotEmpty &&
        (resolvedUrl.startsWith('http://') ||
            resolvedUrl.startsWith('https://') ||
            resolvedUrl.startsWith('assets/') ||
            resolvedUrl.startsWith('asset://') ||
            resolvedUrl.startsWith('file://'));

    final String initial;
    if (senderName != null && senderName!.trim().isNotEmpty) {
      final name = senderName!.trim();
      if (name.toLowerCase() == 'you') {
        final currentUserName =
            MembersCacheService.instance.currentUserDisplayName;
        if (currentUserName != null &&
            currentUserName.trim().isNotEmpty &&
            currentUserName.toLowerCase() != 'you') {
          initial = currentUserName.trim()[0].toUpperCase();
        } else {
          initial = 'Y';
        }
      } else {
        initial = name[0].toUpperCase();
      }
    } else {
      initial = '?';
    }

    final Color senderColor = _getSenderColor(senderId ?? senderName ?? '?');
    final Color bgColor = isMine
        ? Colors.white.withValues(alpha: 0.22)
        : senderColor.withValues(alpha: 0.14);

    final Color textColor = isMine ? Colors.white : senderColor;
    final Color borderColor = isMine
        ? Colors.white.withValues(alpha: 0.55)
        : senderColor.withValues(alpha: 0.35);

    Widget imageWidget;
    if (hasValidImage) {
      if (resolvedUrl.startsWith('assets/') || resolvedUrl.startsWith('asset://')) {
        final cleanAsset = resolvedUrl.replaceFirst('asset://', '');
        imageWidget = Image.asset(
          cleanAsset,
          width: 22,
          height: 22,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildHeaderInitial(initial, textColor),
        );
      } else if (resolvedUrl.startsWith('file://')) {
        final cleanPath = resolvedUrl.replaceFirst('file://', '');
        imageWidget = Image.file(
          File(cleanPath),
          width: 22,
          height: 22,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildHeaderInitial(initial, textColor),
        );
      } else {
        imageWidget = Image.network(
          resolvedUrl,
          width: 22,
          height: 22,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildHeaderInitial(initial, textColor),
        );
      }
    } else {
      imageWidget = _buildHeaderInitial(initial, textColor);
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
      ),
      child: ClipOval(child: imageWidget),
    );
  }

  Widget _buildHeaderInitial(String initial, Color textColor) {
    return Center(
      child: Text(
        initial,
        style: TextStyle(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    String? effectiveAvatar = senderAvatar?.trim();
    if (effectiveAvatar == null || effectiveAvatar.isEmpty) {
      if (senderId != null && senderId!.isNotEmpty) {
        final cached = MembersCacheService.instance.getMemberById(senderId!);
        effectiveAvatar = cached?['profile_photo_url']?.toString() ??
            cached?['profile_photo']?.toString() ??
            cached?['profilePhotoUrl']?.toString() ??
            cached?['avatar']?.toString() ??
            cached?['avatar_url']?.toString() ??
            cached?['avatarUrl']?.toString() ??
            cached?['profile_pic']?.toString() ??
            cached?['profilePic']?.toString() ??
            cached?['photo']?.toString() ??
            cached?['image']?.toString();
      }
    }

    if (senderId != null && senderId!.isNotEmpty) {
      return UserStatusAvatar(
        userId: senderId!,
        avatarUrl: effectiveAvatar ?? '',
        userName: senderName,
        size: 34,
        showRank: false,
      );
    }

    final resolvedUrl = (effectiveAvatar != null && effectiveAvatar.isNotEmpty)
        ? MediaUrlUtils.resolveMediaUrl(effectiveAvatar)
        : '';
    final hasImage = resolvedUrl.isNotEmpty && resolvedUrl.startsWith('http');

    if (hasImage) {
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
          image: DecorationImage(
            image: NetworkImage(resolvedUrl),
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    final initial = (senderName != null && senderName!.trim().isNotEmpty)
        ? senderName!.trim()[0].toUpperCase()
        : '?';

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: _getSenderColor(senderId ?? senderName ?? '?').withValues(alpha: 0.15),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: _getSenderColor(senderId ?? senderName ?? '?'),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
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
