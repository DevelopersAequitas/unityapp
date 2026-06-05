import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_state.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/bloc/chat/bloc/chat_bloc.dart';
import 'package:unity/bloc/chat/bloc/chat_event.dart';
import 'package:unity/bloc/chat/bloc/chat_state.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/chat_widgets/chat_input_bar.dart';
import 'package:unity/widgets/chat_widgets/chat_emoji_picker.dart';
import 'package:unity/widgets/chat_widgets/message_list_view.dart';
import 'package:photo_view/photo_view.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:unity/features/notifications/presentation/bloc/notification_event.dart';

class ChatScreen extends StatelessWidget {
  final Chat chat;

  const ChatScreen({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChatBloc(
        chatService: ChatService(),
        cacheService: ChatCacheService(),
        realtimeService: RealtimeService(),
        voiceRecordingService: VoiceRecordingService(),
        peerService: PeerService(),
        chat: chat,
      )..add(ChatStarted(chat.id)),
      child: _ChatScreenContent(chat: chat),
    );
  }
}

class _ChatScreenContent extends StatefulWidget {
  final Chat chat;
  const _ChatScreenContent({required this.chat});

  @override
  State<_ChatScreenContent> createState() => _ChatScreenContentState();
}

class _ChatScreenContentState extends State<_ChatScreenContent> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();
  final Map<String, GlobalKey> _messageKeys = {};
  final ChatService _chatService = ChatService();
  Offset _recordingSwipeOffset = Offset.zero;
  int _prevUnreadCount = -1;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onMessageChanged);
  }

  @override
  void dispose() {
    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _onMessageChanged() {
    final isTyping = _messageController.text.trim().isNotEmpty;
    context.read<ChatBloc>().add(TypingStatusChanged(isTyping));
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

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
          context.read<ChatBloc>().add(FilesPicked([result['file'] as File]));
        }
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      if (!mounted) return;
      context.read<ChatBloc>().add(FilesPicked([File(video.path)]));
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _imagePicker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      if (!mounted) return;
      context.read<ChatBloc>().add(FilesPicked([File(photo.path)]));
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

  Widget _buildOption(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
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

  void _showBulkDeleteOptions(List<ChatMessage> selectedMessages) {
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
                title: Text(
                  'Delete ${selectedMessages.length} messages for me',
                ),
                onTap: () {
                  Navigator.pop(bCtx);
                  context.read<ChatBloc>().add(
                    BulkDeleteMessages(selectedMessages, false),
                  );
                },
              ),
              ListTile(
                title: const Text(
                  'Delete for everyone',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(bCtx);
                  context.read<ChatBloc>().add(
                    BulkDeleteMessages(selectedMessages, true),
                  );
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
      if (sender == null) continue;
      if (sender.id == currentUserId) continue;
      final url = sender.profilePhotoUrl;
      if (url != null && url.trim().isNotEmpty) {
        return url;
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
        // leading: IconButton(
        //   icon: const Icon(Icons.close, color: AppColor.textPrimary),
        //   onPressed: () =>
        //       context.read<ChatBloc>().add(const SelectionModeToggled()),
        // ),
        title: Text(
          state.selectedMessageIds.length == 1
              ? '1 selected'
              : '${state.selectedMessageIds.length} selected',
          style: AppTypography.title.withColor(AppColor.textPrimary),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_outlined,
              color: AppColor.textPrimary,
            ),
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
                  style: AppTypography.appBarTitle.withColor(
                    AppColor.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                BlocBuilder<UserStatusBloc, UserStatusState>(
                  builder: (context, statusState) {
                    final isOnline =
                        statusState.onlineUsers[other?.id] ?? false;

                    return Text(
                      state.otherIsTyping
                          ? 'Typing...'
                          : (isOnline ? 'Online' : 'Offline'),
                      style: AppTypography.captionSmall.copyWith(
                        color: state.otherIsTyping
                            ? AppColor.primary
                            : AppColor.textSecondary,
                        fontWeight: state.otherIsTyping
                            ? FontWeight.bold
                            : FontWeight.normal,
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatBloc, ChatState>(
      listener: (context, state) {
        if (state.status == ChatStatus.loaded &&
            state.firstUnreadMessageId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final key = _messageKeys[state.firstUnreadMessageId];
            if (key?.currentContext != null) {
              Scrollable.ensureVisible(key!.currentContext!, alignment: 0.1);
            }
          });
        }
        if (state.status == ChatStatus.loaded &&
            state.unreadFromOtherCount != _prevUnreadCount) {
          _prevUnreadCount = state.unreadFromOtherCount;
          if (state.unreadFromOtherCount >= 0) {
            // Even if 0, we might want to clear existing ones if it just changed
            context.read<NotificationBloc>().add(
              MarkNotificationsByChatIdEvent(widget.chat.id),
            );
          }
        }
      },
      builder: (context, state) {
        final currentUserId = widget.chat.otherUser?.id == widget.chat.user1Id
            ? widget.chat.user2Id
            : widget.chat.user1Id;

        return Scaffold(
          backgroundColor: AppColor.chatBackground,
          appBar: _buildAppBar(state, currentUserId),
          body: Column(
            children: [
              Expanded(
                child: MessageListView(
                  messages: state.messages,
                  isLoading: state.status == ChatStatus.loading,
                  error: state.error,
                  scrollController: _scrollController,
                  currentUserId: currentUserId,
                  isSelectionMode: state.isSelectionMode,
                  selectedMessageIds: state.selectedMessageIds,
                  firstUnreadMessageId: state.firstUnreadMessageId,
                  unreadCount: state.unreadFromOtherCount,
                  messageKeys: _messageKeys,
                  chatService: _chatService,
                  onLongPress: (id) =>
                      context.read<ChatBloc>().add(SelectionModeToggled(id)),
                  onTap: (id) {
                    if (state.isSelectionMode) {
                      context.read<ChatBloc>().add(MessageSelected(id));
                    }
                  },
                  onSelectionTap: (id) =>
                      context.read<ChatBloc>().add(MessageSelected(id)),
                  onShowFullScreenImage: _onShowFullScreenImage,
                  onPlayVideo: _onPlayVideo,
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
              if (!state.isSelectionMode) ...[
                ChatInputBar(
                  messageController: _messageController,
                  focusNode: _inputFocusNode,
                  selectedFiles: state.selectedFiles,
                  isRecordingVoice: state.isRecordingVoice,
                  isEmojiPickerVisible: state.isEmojiPickerVisible,
                  isBlockedByMe: state.isBlockedByMe,
                  hasBlockedMe: state.hasBlockedMe,
                  onUnblock: () {
                    context.read<ChatBloc>().add(const PeerUnblocked());
                  },
                  onTextChanged: (val) {
                    context.read<ChatBloc>().add(
                      TypingStatusChanged(val.trim().isNotEmpty),
                    );
                  },
                  onToggleEmoji: () {
                    context.read<ChatBloc>().add(const EmojiPickerToggled());
                    if (!state.isEmojiPickerVisible) {
                      _inputFocusNode.unfocus();
                    } else {
                      _inputFocusNode.requestFocus();
                    }
                  },
                  onShowAttachments: _showAttachmentOptions,
                  onTakePhoto: _takePhoto,
                  onSend: () {
                    context.read<ChatBloc>().add(
                      MessageSent(_messageController.text),
                    );
                    _messageController.clear();
                    _scrollToBottom();
                  },
                  onToggleVoice: () {
                    if (state.isRecordingVoice) {
                      context.read<ChatBloc>().add(
                        const VoiceRecordingStopped(),
                      );
                    } else {
                      context.read<ChatBloc>().add(
                        const VoiceRecordingStarted(),
                      );
                    }
                  },
                  onRemoveFile: (idx) =>
                      context.read<ChatBloc>().add(FileRemoved(idx)),
                  recordingDuration: state.recordingDurationSeconds,
                  recordingSwipeOffset: _recordingSwipeOffset,
                  onRecordingDragUpdate: (details) {
                    setState(() {
                      _recordingSwipeOffset = Offset(
                        (_recordingSwipeOffset.dx + details.delta.dx).clamp(
                          0,
                          200,
                        ),
                        0,
                      );
                    });
                  },
                  onRecordingDragEnd: (details) {
                    if (_recordingSwipeOffset.dx > 80) {
                      context.read<ChatBloc>().add(
                        const VoiceRecordingCancelled(),
                      );
                    }
                    setState(() {
                      _recordingSwipeOffset = Offset.zero;
                    });
                  },
                ),
                if (state.isEmojiPickerVisible)
                  ChatEmojiPicker(
                    onEmojiSelected: (emoji) {
                      _messageController.text += emoji;
                    },
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
