import 'dart:io';
import 'dart:async';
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
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

class ChatScreen extends StatelessWidget {
  final models.Chat chat;
  final String? initialMessage;

  const ChatScreen({super.key, required this.chat, this.initialMessage});

  @override
  Widget build(BuildContext context) {
    if (AccessControlService.isFreePeer) {
      return Scaffold(
        appBar: AppBar(
          title: Text(chat.otherUser?.displayName ?? 'Chat'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 64,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Direct Chat Blocked',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Direct chatting is a premium feature. Please upgrade your plan to unlock direct messaging.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(context, SubscriptionScreen.route());
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Upgrade Now'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return BlocProvider(
      create: (context) => ChatBloc(
        chatService: ChatService(),
        cacheService: ChatCacheService(),
        realtimeService: RealtimeService(),
        chat: chat,
      )..add(ChatStarted(chat.id)),
      child: _ChatScreenContent(chat: chat, initialMessage: initialMessage),
    );
  }
}

class _ChatScreenContent extends StatefulWidget {
  final models.Chat chat;
  final String? initialMessage;
  const _ChatScreenContent({required this.chat, this.initialMessage});

  @override
  State<_ChatScreenContent> createState() => _ChatScreenContentState();
}

class _ChatScreenContentState extends State<_ChatScreenContent> {
  final ImagePicker _imagePicker = ImagePicker();
  final ChatService _chatService = ChatService();
  final MutableChatController _chatController = MutableChatController();
  int _prevUnreadCount = -1;

  late String _currentUserId;
  late final TextEditingController _textEditingController;

  @override
  void initState() {
    super.initState();
    _currentUserId = _resolveCurrentUserId();
    _textEditingController = TextEditingController(text: widget.initialMessage);
    _initAuthUserId();
  }

  Future<void> _initAuthUserId() async {
    try {
      final authId = await AuthStorage().getUserId();
      if (authId != null && authId.isNotEmpty && mounted) {
        if (_currentUserId != authId) {
          setState(() {
            _currentUserId = authId;
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _textEditingController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  String _resolveCurrentUserId() {
    final otherId = widget.chat.otherUser?.id;
    if (otherId != null && otherId.isNotEmpty) {
      if (otherId == widget.chat.user1Id && widget.chat.user2Id.isNotEmpty) {
        return widget.chat.user2Id;
      } else if (otherId == widget.chat.user2Id && widget.chat.user1Id.isNotEmpty) {
        return widget.chat.user1Id;
      }
    }
    return widget.chat.user1Id.isNotEmpty ? widget.chat.user1Id : '';
  }

  List<Message> _getMappedMessages(List<models.ChatMessage> messages) {
    final sorted = List<models.ChatMessage>.from(messages)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted
        .map((m) => _mapToChatTypesMessage(m))
        .toList()
        .reversed
        .toList();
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
        final bloc = context.read<ChatBloc>();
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
          final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
          final tempMessage = models.ChatMessage(
            id: tempId,
            chatId: widget.chat.id,
            senderId: _currentUserId,
            content: '',
            isRead: false,
            createdAt: DateTime.now(),
            attachments: [
              models.ChatAttachment(
                fileId: tempId,
                kind: 'image',
                name: file.path.split('/').last.split('\\').last,
                mime: 'image/jpeg',
                size: file.lengthSync(),
                url: file.path,
              ),
            ],
          );
          final currentMsgs = List<models.ChatMessage>.from(bloc.state.messages)..add(tempMessage);
          _chatController.setMessages(_getMappedMessages(currentMsgs));
          try {
            await _chatService.sendMessageWithAttachments(
              widget.chat.id,
              content: '',
              files: [file],
            );
            if (!mounted) return;
            bloc.add(ChatStarted(widget.chat.id));
          } catch (e) {
            debugPrint('Image upload error: $e');
            if (!mounted) return;
            bloc.add(ChatStarted(widget.chat.id));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to share image: ${e.toString().replaceAll('Exception: ', '')}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      if (!mounted) return;
      final file = File(video.path);
      final bloc = context.read<ChatBloc>();

      final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final tempMessage = models.ChatMessage(
        id: tempId,
        chatId: widget.chat.id,
        senderId: _currentUserId,
        content: '',
        isRead: false,
        createdAt: DateTime.now(),
        attachments: [
          models.ChatAttachment(
            fileId: tempId,
            kind: 'video',
            name: file.path.split('/').last.split('\\').last,
            mime: 'video/mp4',
            size: file.lengthSync(),
            url: file.path,
          ),
        ],
      );
      final currentMsgs = List<models.ChatMessage>.from(bloc.state.messages)..add(tempMessage);
      _chatController.setMessages(_getMappedMessages(currentMsgs));

      try {
        await _chatService.sendMessageWithAttachments(
          widget.chat.id,
          content: '',
          files: [file],
        );
        if (!mounted) return;
        bloc.add(ChatStarted(widget.chat.id));
      } catch (e) {
        debugPrint('Video upload error: $e');
        if (!mounted) return;
        bloc.add(ChatStarted(widget.chat.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share video: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _imagePicker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      if (!mounted) return;
      final file = File(photo.path);
      final bloc = context.read<ChatBloc>();

      final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final tempMessage = models.ChatMessage(
        id: tempId,
        chatId: widget.chat.id,
        senderId: _currentUserId,
        content: '',
        isRead: false,
        createdAt: DateTime.now(),
        attachments: [
          models.ChatAttachment(
            fileId: tempId,
            kind: 'image',
            name: file.path.split('/').last.split('\\').last,
            mime: 'image/jpeg',
            size: file.lengthSync(),
            url: file.path,
          ),
        ],
      );
      final currentMsgs = List<models.ChatMessage>.from(bloc.state.messages)..add(tempMessage);
      _chatController.setMessages(_getMappedMessages(currentMsgs));

      try {
        await _chatService.sendMessageWithAttachments(
          widget.chat.id,
          content: '',
          files: [file],
        );
        if (!mounted) return;
        bloc.add(ChatStarted(widget.chat.id));
      } catch (e) {
        debugPrint('Photo upload error: $e');
        if (!mounted) return;
        bloc.add(ChatStarted(widget.chat.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share photo: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ),
        );
      }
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

  String _resolveOtherAvatarUrl(ChatState state) {
    final fromChat = widget.chat.otherUser?.profilePhotoUrl;
    if (fromChat != null && fromChat.trim().isNotEmpty) {
      return fromChat;
    }
    for (final msg in state.messages) {
      final sender = msg.sender;
      if (sender == null || sender.id == _currentUserId) continue;
      if (sender.profilePhotoUrl != null &&
          sender.profilePhotoUrl!.trim().isNotEmpty) {
        return sender.profilePhotoUrl!;
      }
    }
    return '';
  }

  Message _mapToChatTypesMessage(models.ChatMessage msg) {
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
    return BlocListener<ChatBloc, ChatState>(
      listenWhen: (prev, curr) =>
          (curr.status == ChatStatus.loaded &&
              curr.unreadFromOtherCount != prev.unreadFromOtherCount) ||
          prev.messages != curr.messages ||
          (curr.status == ChatStatus.loaded &&
              prev.status != ChatStatus.loaded),
      listener: (context, state) {
        if (state.unreadFromOtherCount != _prevUnreadCount) {
          _prevUnreadCount = state.unreadFromOtherCount;
          if (state.unreadFromOtherCount >= 0) {
            context.read<NotificationBloc>().add(
              MarkNotificationsByChatIdEvent(widget.chat.id),
            );
          }
        }
        final mappedMessages = _getMappedMessages(state.messages);
        _chatController.setMessages(mappedMessages);
      },
      child: BlocBuilder<ChatBloc, ChatState>(
        buildWhen: (prev, curr) => prev.isSelectionMode != curr.isSelectionMode,
        builder: (context, state) {
          return PopScope(
            canPop: !state.isSelectionMode,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) return;
              if (state.isSelectionMode) {
                context.read<ChatBloc>().add(const SelectionModeToggled());
              }
            },
            child: Scaffold(
              backgroundColor: AppColor.chatBackground,
              appBar: _AppBarWrapper(
                chat: widget.chat,
                currentUserId: _currentUserId,
                resolveAvatarUrl: _resolveOtherAvatarUrl,
                showBulkDeleteOptions: _showBulkDeleteOptions,
              ),
              body: Column(
          children: [
            Expanded(
              child: BlocBuilder<ChatBloc, ChatState>(
                buildWhen: (prev, curr) {
                  if (prev.status != curr.status) {
                    return true;
                  }
                  if (prev.isSelectionMode != curr.isSelectionMode ||
                      prev.selectedMessageIds != curr.selectedMessageIds) {
                    return true;
                  }
                  if (prev.messages.length != curr.messages.length) {
                    return true;
                  }
                  for (int i = 0; i < prev.messages.length; i++) {
                    if (prev.messages[i].id != curr.messages[i].id ||
                        prev.messages[i].isRead != curr.messages[i].isRead ||
                        prev.messages[i].content != curr.messages[i].content) {
                      return true;
                    }
                  }
                  return false;
                },
                builder: (context, state) {
                  if (state.messages.isEmpty &&
                      (state.status == ChatStatus.initial ||
                          state.status == ChatStatus.loading)) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final mappedMessages = _getMappedMessages(state.messages);

                  // Keep messages in sync with stable controller if length differs
                  if (_chatController.messages.length !=
                      mappedMessages.length) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _chatController.setMessages(mappedMessages);
                    });
                  }

                  return Chat(
                    key: ValueKey('chat_${widget.chat.id}'),
                    currentUserId: _currentUserId,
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
                    chatController: _chatController,
                    onMessageSend: (text) {
                      context.read<ChatBloc>().add(MessageSent(text));
                    },
                    onAttachmentTap: _showAttachmentOptions,
                    theme: ChatTheme.light(),
                    builders: Builders(
                      composerBuilder: (context) => Composer(
                        textEditingController: _textEditingController,
                      ),
                      chatMessageBuilder:
                          (
                            context,
                            message,
                            index,
                            animation,
                            child, {
                            isRemoved,
                            required isSentByMe,
                            groupStatus,
                          }) {
                            final models.ChatMessage? dbMessage =
                                message.metadata?['dbMessage']
                                    as models.ChatMessage?;
                            if (dbMessage == null) return child;
                            final isMine = dbMessage.senderId == _currentUserId;

                            final List<UnifiedAttachment> unifiedAttachments =
                                dbMessage.attachments.map((a) {
                                  ChatAttachmentType type =
                                      ChatAttachmentType.file;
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
                              isSelected: state.selectedMessageIds.contains(
                                dbMessage.id,
                              ),
                              onLongPress: () {
                                context.read<ChatBloc>().add(
                                  SelectionModeToggled(dbMessage.id),
                                );
                              },
                              onTap: () {
                                if (state.isSelectionMode) {
                                  context.read<ChatBloc>().add(
                                    MessageSelected(dbMessage.id),
                                  );
                                }
                              },
                              onSelectionTap: () {
                                context.read<ChatBloc>().add(
                                  MessageSelected(dbMessage.id),
                                );
                              },
                              onShowFullScreenImage: _onShowFullScreenImage,
                              onPlayVideo: _onPlayVideo,
                            );
                          },
                    ),
                  );
                },
              ),
            ),
            BlocBuilder<ChatBloc, ChatState>(
              buildWhen: (prev, curr) =>
                  prev.otherIsTyping != curr.otherIsTyping ||
                  prev.isSelectionMode != curr.isSelectionMode,
              builder: (context, state) {
                if (state.isSelectionMode || !state.otherIsTyping) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(left: 20, bottom: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      height: 30,
                      width: 60,
                      child: Lottie.asset('assets/typing.json'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  },
),
    );
  }
}

/// Separate widget for the AppBar so it only rebuilds on selection/typing changes,
/// never on new messages arriving.
class _AppBarWrapper extends StatelessWidget implements PreferredSizeWidget {
  final models.Chat chat;
  final String currentUserId;
  final String Function(ChatState) resolveAvatarUrl;
  final void Function(List<models.ChatMessage>) showBulkDeleteOptions;

  const _AppBarWrapper({
    required this.chat,
    required this.currentUserId,
    required this.resolveAvatarUrl,
    required this.showBulkDeleteOptions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (prev, curr) =>
          prev.isSelectionMode != curr.isSelectionMode ||
          prev.selectedMessageIds != curr.selectedMessageIds ||
          prev.otherIsTyping != curr.otherIsTyping,
      builder: (context, state) {
        if (state.isSelectionMode) {
          return SharedAppBar(
            backgroundColor: Colors.white,
            iconColor: AppColor.textPrimary,
            elevation: 0,
            canShowBack: true,
            leading: IconButton(
              icon: Icon(
                Icons.close,
                color: AppColor.textPrimary,
              ),
              onPressed: () {
                context.read<ChatBloc>().add(const SelectionModeToggled());
              },
            ),
            title: Text(
              '${state.selectedMessageIds.length} selected',
              style: AppTypography.title.withColor(AppColor.textPrimary),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  Icons.delete_outlined,
                  color: state.selectedMessageIds.isEmpty
                      ? AppColor.textTertiary
                      : AppColor.error,
                ),
                onPressed: state.selectedMessageIds.isEmpty
                    ? null
                    : () {
                        final selected = state.messages
                            .where(
                              (m) => state.selectedMessageIds.contains(m.id),
                            )
                            .toList();
                        showBulkDeleteOptions(selected);
                      },
              ),
            ],
          );
        }

        final other = chat.otherUser;
        final title = other?.displayName ?? 'Chat';
        final avatarUrl = resolveAvatarUrl(state);

        return SharedAppBar(
          title: InkWell(
            onTap: () {
              if (other?.id != null && other!.id.isNotEmpty) {
                String? currentUserId;
                try {
                  final peersState = context.read<PeersBloc>().state;
                  if (peersState is PeersLoaded) {
                    currentUserId = peersState.currentUserId;
                  }
                } catch (_) {}
                try {
                  if (currentUserId == null) {
                    final profileState = context.read<ProfileBloc>().state;
                    if (profileState is ProfileSuccess) {
                      currentUserId = profileState.profile.id;
                    }
                  }
                } catch (_) {}

                if (currentUserId != null && other.id == currentUserId) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfileScreen(isOwnProfile: true),
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MemberProfileScreen(memberId: other.id),
                    ),
                  );
                }
              }
            },
            child: Row(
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
                          return BlocBuilder<ChatBloc, ChatState>(
                            buildWhen: (prev, curr) =>
                                prev.otherIsTyping != curr.otherIsTyping,
                            builder: (context, chatState) {
                              return Text(
                                chatState.otherIsTyping
                                    ? 'Typing...'
                                    : (isOnline ? 'Online' : 'Offline'),
                                style: AppTypography.captionSmall.copyWith(
                                  color: chatState.otherIsTyping
                                      ? AppColor.primary
                                      : AppColor.textSecondary,
                                  fontWeight: chatState.otherIsTyping
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MutableChatController extends InMemoryChatController {
  MutableChatController({super.messages});

  @override
  Future<void> setMessages(
    List<Message> messages, {
    bool animated = true,
  }) async {
    final newIds = messages.map((m) => m.id).toSet();
    final toRemove = this.messages
        .where((m) => !newIds.contains(m.id))
        .toList();
    for (final msg in toRemove) {
      await removeMessage(msg);
    }

    final currentIds = this.messages.map((m) => m.id).toSet();
    final toInsert = messages.where((m) => !currentIds.contains(m.id)).toList();
    if (toInsert.isNotEmpty) {
      if (this.messages.isEmpty) {
        await insertAllMessages(toInsert);
      } else {
        for (final msg in toInsert) {
          await insertMessage(msg);
        }
      }
    }
  }
}
