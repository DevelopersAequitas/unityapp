import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:photo_view/photo_view.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';

import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_state.dart';
import 'package:unity/models/chat_models.dart' as models;
import 'package:unity/bloc/chat/chat_bloc.dart';
import 'package:unity/bloc/chat/chat_event.dart';
import 'package:unity/bloc/chat/chat_state.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:unity/features/notifications/presentation/bloc/notification_event.dart';
import 'package:unity/shared_widgets/unified_chat_bubble.dart';

class ChatScreen extends StatelessWidget {
  final models.Chat chat;

  const ChatScreen({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChatBloc(
        chatService: ChatService(),
        cacheService: ChatCacheService(),
        realtimeService: RealtimeService(),
        chat: chat,
      )..add(ChatStarted(chat.id)),
      child: _ChatScreenContent(chat: chat),
    );
  }
}

class _ChatScreenContent extends StatefulWidget {
  final models.Chat chat;
  const _ChatScreenContent({required this.chat});

  @override
  State<_ChatScreenContent> createState() => _ChatScreenContentState();
}

class _ChatScreenContentState extends State<_ChatScreenContent> {
  final ImagePicker _imagePicker = ImagePicker();
  final ChatService _chatService = ChatService();
  int _prevUnreadCount = -1;

  void _onShowFullScreenImage(String url, String name) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(name),
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          backgroundColor: Colors.black,
          body: PhotoView(
            imageProvider: NetworkImage(url),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
          ),
        ),
      ),
    );
  }

  void _onPlayVideo(String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          backgroundColor: Colors.black,
          body: Center(child: OptimizedVideoPlayer(videoUrl: url)),
        ),
      ),
    );
  }

  Future<void> _pickImageFromGallery() async {
    final images = await _imagePicker.pickMultiImage(imageQuality: 80);
    if (images.isNotEmpty) {
      for (final image in images) {
        if (!mounted) return;
        final result = await Navigator.of(context).push<Map<String, dynamic>>(
          MaterialPageRoute(
            builder: (context) => ImageEditorScreen(
              imageFile: File(image.path),
              editType: ImageEditType.chatMedia,
              title: 'Edit Chat Media',
            ),
          ),
        );
        if (!mounted) return;
        if (result != null && result['success'] == true) {
          final file = result['file'] as File;
          context.read<ChatBloc>().add(MessageSent('[Image]'));
          await _chatService.sendMessageWithAttachments(widget.chat.id, content: '', files: [file]);
          context.read<ChatBloc>().add(ChatStarted(widget.chat.id));
        }
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      if (!mounted) return;
      context.read<ChatBloc>().add(MessageSent('[Video]'));
      await _chatService.sendMessageWithAttachments(widget.chat.id, content: '', files: [File(video.path)]);
      context.read<ChatBloc>().add(ChatStarted(widget.chat.id));
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _imagePicker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      if (!mounted) return;
      context.read<ChatBloc>().add(MessageSent('[Photo]'));
      await _chatService.sendMessageWithAttachments(widget.chat.id, content: '', files: [File(photo.path)]);
      context.read<ChatBloc>().add(ChatStarted(widget.chat.id));
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bCtx) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Share Content', style: AppTypography.title.semiBold),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildOption(
                    Icons.photo_library,
                    'Gallery',
                    Colors.purple,
                    () {
                      Navigator.pop(bCtx);
                      _pickImageFromGallery();
                    },
                  ),
                  _buildOption(Icons.videocam, 'Video', Colors.orange, () {
                    Navigator.pop(bCtx);
                    _pickVideoFromGallery();
                  }),
                  _buildOption(Icons.camera_alt, 'Camera', Colors.pink, () {
                    Navigator.pop(bCtx);
                    _takePhoto();
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.1),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(label, style: AppTypography.captionSmall),
        ],
      ),
    );
  }

  void _showBulkDeleteOptions(List<models.ChatMessage> selectedMessages) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bCtx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('Delete ${selectedMessages.length} messages for me'),
                onTap: () {
                  Navigator.pop(bCtx);
                  context.read<ChatBloc>().add(BulkDeleteMessages(selectedMessages, false));
                },
              ),
              ListTile(
                title: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(bCtx);
                  context.read<ChatBloc>().add(BulkDeleteMessages(selectedMessages, true));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _resolveOtherAvatarUrl(ChatState state, String currentUserId) {
    final fromChat = widget.chat.otherUser?.profilePhotoUrl;
    if (fromChat != null && fromChat.trim().isNotEmpty) {
      return fromChat;
    }
    for (final msg in state.messages) {
      final sender = msg.sender;
      if (sender == null || sender.id == currentUserId) continue;
      if (sender.profilePhotoUrl != null && sender.profilePhotoUrl!.trim().isNotEmpty) {
        return sender.profilePhotoUrl!;
      }
    }
    return '';
  }

  PreferredSizeWidget _buildAppBar(ChatState state, String currentUserId) {
    if (state.isSelectionMode) {
      return SharedAppBar(
        backgroundColor: Colors.black,
        iconColor: AppColor.textPrimary,
        elevation: 0,
        canShowBack: true,
        title: Text(
          '${state.selectedMessageIds.length} selected',
          style: AppTypography.title.withColor(AppColor.textPrimary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outlined, color: AppColor.textPrimary),
            onPressed: state.selectedMessageIds.isEmpty
                ? null
                : () {
                    final selected = state.messages
                        .where((m) => state.selectedMessageIds.contains(m.id))
                        .toList();
                    _showBulkDeleteOptions(selected);
                  },
          ),
        ],
      );
    }

    final other = widget.chat.otherUser;
    final title = other?.displayName ?? 'Chat';
    final avatarUrl = _resolveOtherAvatarUrl(state, currentUserId);

    return SharedAppBar(
      title: Row(
        children: [
          UserStatusAvatar(
            userId: other?.id ?? '',
            avatarUrl: avatarUrl,
            userName: title,
            size: AppAvatarSizes.getDiameter(AppAvatarSizes.medium),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTypography.appBarTitle.withColor(AppColor.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
                BlocBuilder<UserStatusBloc, UserStatusState>(
                  builder: (context, statusState) {
                    final isOnline = statusState.onlineUsers[other?.id] ?? false;
                    return Text(
                      state.otherIsTyping
                          ? 'Typing...'
                          : (isOnline ? 'Online' : 'Offline'),
                      style: AppTypography.captionSmall.copyWith(
                        color: state.otherIsTyping ? AppColor.primary : AppColor.textSecondary,
                        fontWeight: state.otherIsTyping ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Message _mapToChatTypesMessage(models.ChatMessage msg, String currentUserId) {
    return Message.text(
      id: msg.id,
      authorId: msg.senderId,
      text: msg.content,
      createdAt: msg.createdAt,
      metadata: {'dbMessage': msg},
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatBloc, ChatState>(
      listener: (context, state) {
        if (state.status == ChatStatus.loaded && state.unreadFromOtherCount != _prevUnreadCount) {
          _prevUnreadCount = state.unreadFromOtherCount;
          if (state.unreadFromOtherCount >= 0) {
            context.read<NotificationBloc>().add(MarkNotificationsByChatIdEvent(widget.chat.id));
          }
        }
      },
      builder: (context, state) {
        final currentUserId = widget.chat.otherUser?.id == widget.chat.user1Id
            ? widget.chat.user2Id
            : widget.chat.user1Id;

        final sortedDbMessages = List<models.ChatMessage>.from(state.messages)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final mappedMessages = sortedDbMessages
            .map((m) => _mapToChatTypesMessage(m, currentUserId))
            .toList();
        final reversedMessages = mappedMessages.reversed.toList();

        return Scaffold(
          backgroundColor: AppColor.chatBackground,
          appBar: _buildAppBar(state, currentUserId),
          body: Column(
            children: [
              Expanded(
                child: Chat(
                  key: ValueKey(state.messages.isEmpty
                      ? 'empty'
                      : '${state.messages.first.id}_${state.messages.first.isRead}_${state.messages.length}'),
                  currentUserId: currentUserId,
                  resolveUser: (userId) async {
                    if (userId == widget.chat.otherUser?.id) {
                      return User(
                        id: widget.chat.otherUser!.id,
                        name: widget.chat.otherUser!.displayName,
                        imageSource: widget.chat.otherUser!.profilePhotoUrl,
                      );
                    }
                    return User(id: userId);
                  },
                  chatController: InMemoryChatController(messages: reversedMessages),
                  onMessageSend: (text) {
                    context.read<ChatBloc>().add(MessageSent(text));
                  },
                  onAttachmentTap: _showAttachmentOptions,
                  theme: ChatTheme.light(),
                  builders: Builders(
                    chatMessageBuilder: (context, message, index, animation, child, {isRemoved, required isSentByMe, groupStatus}) {
                      final models.ChatMessage? dbMessage = message.metadata?['dbMessage'] as models.ChatMessage?;
                      if (dbMessage == null) return child;
                      final isMine = dbMessage.senderId == currentUserId;

                      final List<UnifiedAttachment> unifiedAttachments = dbMessage.attachments.map((a) {
                        ChatAttachmentType type = ChatAttachmentType.file;
                        if (a.isImage) {
                          type = ChatAttachmentType.image;
                        } else if (a.isVideo) {
                          type = ChatAttachmentType.video;
                        } else if (a.isAudio) {
                          type = ChatAttachmentType.voice;
                        }
                        return UnifiedAttachment(
                          url: _chatService.getAttachmentUrl(a.url),
                          name: a.name,
                          type: type,
                        );
                      }).toList();

                      return UnifiedChatBubble(
                        id: dbMessage.id,
                        content: dbMessage.content,
                        time: dbMessage.formattedTime(),
                        isMine: isMine,
                        isRead: dbMessage.isRead,
                        attachments: unifiedAttachments,
                        isSelectionMode: state.isSelectionMode,
                        isSelected: state.selectedMessageIds.contains(dbMessage.id),
                        onLongPress: () {
                          context.read<ChatBloc>().add(SelectionModeToggled(dbMessage.id));
                        },
                        onTap: () {
                          if (state.isSelectionMode) {
                            context.read<ChatBloc>().add(MessageSelected(dbMessage.id));
                          }
                        },
                        onSelectionTap: () {
                          context.read<ChatBloc>().add(MessageSelected(dbMessage.id));
                        },
                        onShowFullScreenImage: _onShowFullScreenImage,
                        onPlayVideo: _onPlayVideo,
                      );
                    },
                  ),
                ),
              ),
              if (!state.isSelectionMode && state.otherIsTyping)
                Padding(
                  padding: const EdgeInsets.only(left: 20, bottom: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      height: 30,
                      width: 60,
                      child: Lottie.asset('assets/typing.json'),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
