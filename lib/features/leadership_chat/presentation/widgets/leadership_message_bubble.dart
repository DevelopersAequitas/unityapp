import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
import 'package:unity/shared_widgets/unified_chat_bubble.dart';

class LeadershipMessageBubble extends StatelessWidget {
  final LeadershipMessage message;
  final bool isSelectionMode;
  final bool isSelected;

  const LeadershipMessageBubble({
    super.key,
    required this.message,
    required this.isSelectionMode,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final List<UnifiedAttachment> unifiedAttachments = [];
    if (message.attachment != null && message.attachment!.isNotEmpty) {
      ChatAttachmentType type = ChatAttachmentType.file;
      final lowerAttr = message.attachment!.toLowerCase();

      if (message.messageType == 'image' ||
          [
            'jpg',
            'jpeg',
            'png',
            'gif',
            'webp',
          ].any((e) => lowerAttr.contains('.$e'))) {
        type = ChatAttachmentType.image;
      } else if (message.messageType == 'video' ||
          ['mp4', 'mov', 'avi', 'webm'].any((e) => lowerAttr.contains('.$e'))) {
        final isActuallyAudio =
            lowerAttr.contains('audio') || lowerAttr.contains('voice');
        type = isActuallyAudio
            ? ChatAttachmentType.voice
            : ChatAttachmentType.video;
      } else if (message.messageType == 'voice' ||
          message.messageType == 'audio' ||
          [
            'm4a',
            'mp3',
            'wav',
            'aac',
            'opus',
          ].any((e) => lowerAttr.contains('.$e'))) {
        type = ChatAttachmentType.voice;
      }

      unifiedAttachments.add(
        UnifiedAttachment(
          url: message.attachment!,
          name: 'Attachment',
          type: type,
        ),
      );
    }

    return UnifiedChatBubble(
      id: message.id,
      content: message.messageText,
      time: DateFormat('h:mm a').format(message.createdAt.toLocal()),
      isMine: message.isMine,
      senderId: message.senderId,
      senderName: message.isMine ? null : message.senderName,
      senderAvatar: message.isMine ? null : message.senderProfilePhoto,
      attachments: unifiedAttachments,
      isSelectionMode: isSelectionMode,

      isSelected: isSelected,
      // isLeadership: true,
      onLongPress: () {
        if (!isSelectionMode) {
          context.read<LeadershipChatBloc>().add(
            LeadershipSelectionModeToggled(message.id),
          );
        }
      },
      onTap: () {
        if (isSelectionMode) {
          context.read<LeadershipChatBloc>().add(
            LeadershipMessageSelected(message.id),
          );
        }
      },
      onSelectionTap: () {
        context.read<LeadershipChatBloc>().add(
          LeadershipMessageSelected(message.id),
        );
      },
      onShowFullScreenImage: (url, name) => _showFullScreenImage(context, url),
      onPlayVideo: (url) => _playVideo(context, url),
    );
  }

  void _showFullScreenImage(BuildContext context, String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: PhotoView(
              imageProvider: NetworkImage(url),
              minScale: PhotoViewComputedScale.contained,
            ),
          ),
        ),
      ),
    );
  }

  void _playVideo(BuildContext context, String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(child: OptimizedVideoPlayer(videoUrl: url)),
        ),
      ),
    );
  }
}
