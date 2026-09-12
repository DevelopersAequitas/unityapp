 import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:unity/services/auth_storage.dart';

import 'package:unity/bloc/circle_chat/circle_chat_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/shared_widgets/unified_chat_bubble.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class CircleGroupChatScreen extends StatelessWidget {
  final CircleModel circle;
  const CircleGroupChatScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CircleChatBloc(
        chatService: CircleChatService(),
        cacheService: CircleChatCacheService(),
      )..add(LoadCircleMessagesEvent(circleId: circle.id)),
      child: _CircleGroupChatContent(circle: circle),
    );
  }
}

class _CircleGroupChatContent extends StatefulWidget {
  final CircleModel circle;
  const _CircleGroupChatContent({required this.circle});

  @override
  State<_CircleGroupChatContent> createState() =>
      _CircleGroupChatContentState();
}

class _CircleGroupChatContentState extends State<_CircleGroupChatContent> {
  final ImagePicker _imagePicker = ImagePicker();
  final CircleChatService _chatService = CircleChatService();
  final MutableChatController _chatController = MutableChatController();
  String _currentUserId = '';

  @override
  void initState() {
    super.initState();
    _loadCurrentUserId();
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUserId() async {
    final userId = await AuthStorage().getUserId();
    if (mounted && userId != null) {
      setState(() {
        _currentUserId = userId;
      });
    }
    if (!MembersCacheService.instance.hasCachedMembers) {
      MembersCacheService.instance.getMembers();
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
    final bloc = context.read<CircleChatBloc>();
    final images = await _imagePicker.pickMultiImage(imageQuality: 80);
    if (images.isNotEmpty) {
      for (final image in images) {
        if (!mounted) return;
        bloc.add(
          SendCircleMessageEvent(
            circleId: widget.circle.id,
            messageText: '[Image]',
          ),
        );
        await _chatService.sendCircleMessageWithFiles(widget.circle.id, '', [
          File(image.path),
        ]);
        if (!mounted) return;
        bloc.add(
          LoadCircleMessagesEvent(circleId: widget.circle.id),
        );
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      if (!mounted) return;
      final bloc = context.read<CircleChatBloc>();
      try {
        await _chatService.sendCircleMessageWithFiles(widget.circle.id, '', [
          File(video.path),
        ]);
        if (!mounted) return;
        bloc.add(
          LoadCircleMessagesEvent(circleId: widget.circle.id),
        );
      } catch (e) {
        debugPrint('Circle video upload error: $e');
        if (!mounted) return;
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
      final bloc = context.read<CircleChatBloc>();
      try {
        await _chatService.sendCircleMessageWithFiles(widget.circle.id, '', [
          File(photo.path),
        ]);
        if (!mounted) return;
        bloc.add(
          LoadCircleMessagesEvent(circleId: widget.circle.id),
        );
      } catch (e) {
        debugPrint('Circle photo upload error: $e');
        if (!mounted) return;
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

  void _showDeleteOptions(BuildContext context, CircleChatLoaded state) {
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
                leading: const Icon(Icons.delete_outline),
                title: Text(
                  'Delete for me (${state.selectedMessageIds.length})',
                ),
                onTap: () {
                  Navigator.pop(bCtx);
                  context.read<CircleChatBloc>().add(
                    DeleteCircleMessagesEvent(
                      state.selectedMessageIds.toList(),
                      forEveryone: false,
                    ),
                  );
                },
              ),
              if (state.messages
                  .where((m) => state.selectedMessageIds.contains(m.id))
                  .every((m) => m.isMine))
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: const Text(
                    'Delete for everyone',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(bCtx);
                    context.read<CircleChatBloc>().add(
                      DeleteCircleMessagesEvent(
                        state.selectedMessageIds.toList(),
                        forEveryone: true,
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Message _mapToChatTypesMessage(CircleChatMessage msg) {
    return Message.text(
      id: msg.id,
      authorId: msg.sender.id,
      text: msg.messageText,
      createdAt: msg.createdAt,
      metadata: {'dbMessage': msg},
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CircleChatBloc, CircleChatState>(
      listener: (context, state) {
        if (state is CircleChatLoaded) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: Colors.red,
              ),
            );
          }
          final sortedDbMessages = List<CircleChatMessage>.from(state.messages)
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final mappedMessages = sortedDbMessages
              .map(_mapToChatTypesMessage)
              .toList();
          final reversedMessages = mappedMessages.reversed.toList();
          _chatController.setMessages(reversedMessages);
        }
      },
      builder: (context, state) {
        final isSelectionMode =
            state is CircleChatLoaded && state.isSelectionMode;
        final selectedCount = state is CircleChatLoaded
            ? state.selectedMessageIds.length
            : 0;

        return PopScope(
          canPop: !isSelectionMode,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (isSelectionMode) {
              context.read<CircleChatBloc>().add(
                const CircleChatSelectionModeToggled(),
              );
            }
          },
          child: Scaffold(
            backgroundColor: AppColor.chatBackground,
            appBar: SharedAppBar(
              backgroundColor: Colors.white,
              iconColor: AppColor.textPrimary,
              title: isSelectionMode
                  ? Text(
                      '$selectedCount selected',
                      style: AppTypography.bodyMedium.semiBold.withColor(
                        AppColor.textPrimary,
                      ),
                    )
                  : _AppBarTitle(circle: widget.circle),
              canShowBack: true,
              leading: isSelectionMode
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => context.read<CircleChatBloc>().add(
                        const CircleChatSelectionModeToggled(),
                      ),
                    )
                  : null,
              actions: isSelectionMode
                  ? [
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: selectedCount > 0
                            ? () => _showDeleteOptions(context, state)
                            : null,
                      ),
                    ]
                  : null,
            ),
            body: _buildBody(state),
          ),
        );
      },
    );
  }

  Widget _buildBody(CircleChatState state) {
    if (state is CircleChatLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is CircleChatError) {
      return ErrorStateView(
        errorMessage: state.message,
        onRetry: () => context.read<CircleChatBloc>().add(
          LoadCircleMessagesEvent(circleId: widget.circle.id),
        ),
      );
    }
    if (state is CircleChatLoaded) {
      String currentUserId = _currentUserId;
      if (currentUserId.isEmpty) {
        final myMsg = state.messages.where((m) => m.isMine).firstOrNull;
        if (myMsg != null && myMsg.sender.id.isNotEmpty) {
          currentUserId = myMsg.sender.id;
        }
      }

      final sortedDbMessages = List<CircleChatMessage>.from(state.messages)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final mappedMessages = sortedDbMessages
          .map(_mapToChatTypesMessage)
          .toList();
      final reversedMessages = mappedMessages.reversed.toList();

      // Keep messages in sync with stable controller if length differs
      if (_chatController.messages.length != reversedMessages.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _chatController.setMessages(reversedMessages);
        });
      }

      return Chat(
        key: ValueKey('circle_chat_${widget.circle.id}'),
        currentUserId: currentUserId,
        resolveUser: (userId) async {
          if (userId == currentUserId) {
            return User(
              id: userId,
              name: 'You',
            );
          }
          final match = state.messages
              .where((m) => m.sender.id == userId)
              .firstOrNull;
          if (match != null) {
            return User(
              id: userId,
              name: match.sender.displayName.isNotEmpty
                  ? match.sender.displayName
                  : 'Member',
              imageSource: match.sender.profilePhotoUrl,
            );
          }
          return User(
            id: userId,
            name: 'Member',
          );
        },
        chatController: _chatController,
        onMessageSend: (text) {
          context.read<CircleChatBloc>().add(
            SendCircleMessageEvent(
              circleId: widget.circle.id,
              messageText: text,
            ),
          );
        },
        onAttachmentTap: _showAttachmentOptions,
        theme: ChatTheme.light(),
        builders: Builders(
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
                final CircleChatMessage? dbMessage =
                    message.metadata?['dbMessage'] as CircleChatMessage?;
                if (dbMessage == null) return child;

                final List<UnifiedAttachment> unifiedAttachments = [];
                if (dbMessage.attachment != null &&
                    dbMessage.attachment!.isNotEmpty) {
                  ChatAttachmentType attachmentType = ChatAttachmentType.file;
                  final lowerAttr = dbMessage.attachment!.toLowerCase();
                  if (dbMessage.messageType == 'image' ||
                      [
                        'jpg',
                        'jpeg',
                        'png',
                        'gif',
                        'webp',
                      ].any((e) => lowerAttr.contains('.$e'))) {
                    attachmentType = ChatAttachmentType.image;
                  } else if (dbMessage.messageType == 'video' ||
                      [
                        'mp4',
                        'mov',
                        'avi',
                      ].any((e) => lowerAttr.contains('.$e'))) {
                    attachmentType = ChatAttachmentType.video;
                  }
                  unifiedAttachments.add(
                    UnifiedAttachment(
                      url: dbMessage.attachment!,
                      name: dbMessage.attachment!.split('/').last,
                      type: attachmentType,
                    ),
                  );
                }

                final isSenderMe = dbMessage.isMine ||
                    (currentUserId.isNotEmpty &&
                        dbMessage.sender.id == currentUserId);

                String peerName = dbMessage.sender.displayName;
                String? peerAvatar = dbMessage.sender.profilePhotoUrl;
                String? peerMedal = dbMessage.sender.medal;

                if (isSenderMe) {
                  if (peerName.isEmpty || peerName == 'Member') {
                    peerName = MembersCacheService.instance.currentUserDisplayName ?? 'You';
                  }
                  if (peerAvatar == null || peerAvatar.isEmpty) {
                    peerAvatar = MembersCacheService.instance.currentUserAvatarUrl;
                  }
                } else {
                  if (peerAvatar == null || peerAvatar.isEmpty || peerName.isEmpty || peerName == 'Member') {
                    final cached = MembersCacheService.instance.getMemberById(dbMessage.sender.id);
                    if (cached != null) {
                      if (peerName.isEmpty || peerName == 'Member') {
                        final name = cached['name'] ??
                            cached['display_name'] ??
                            cached['full_name'] ??
                            '${cached['first_name'] ?? ''} ${cached['last_name'] ?? ''}'.trim();
                        if (name.isNotEmpty && name != 'Member') {
                          peerName = name;
                        }
                      }
                      if (peerAvatar == null || peerAvatar.isEmpty) {
                        peerAvatar = cached['profile_photo_url']?.toString() ??
                            cached['profile_photo']?.toString() ??
                            cached['profilePhotoUrl']?.toString() ??
                            cached['avatar']?.toString() ??
                            cached['avatar_url']?.toString() ??
                            cached['avatarUrl']?.toString() ??
                            cached['profile_pic']?.toString() ??
                            cached['profilePic']?.toString() ??
                            cached['photo']?.toString() ??
                            cached['image']?.toString();
                      }
                      if (peerMedal == null || peerMedal.isEmpty) {
                        peerMedal = cached['medal']?.toString() ?? cached['current_medal']?.toString();
                      }
                    }
                  }
                }

                if (peerName.isEmpty) {
                  peerName = isSenderMe ? 'You' : 'Member';
                }

                return UnifiedChatBubble(
                  id: dbMessage.id,
                  content: dbMessage.messageText,
                  time: dbMessage.formattedTime(),
                  isMine: isSenderMe,
                  senderId: dbMessage.sender.id,
                  senderName: peerName,
                  senderAvatar: peerAvatar,
                  senderMedal: peerMedal,
                  showSenderName: true,
                  attachments: unifiedAttachments,
                  isSelectionMode: state.isSelectionMode,
                  isSelected: state.selectedMessageIds.contains(dbMessage.id),
                  onLongPress: () {
                    context.read<CircleChatBloc>().add(
                      CircleChatSelectionModeToggled(dbMessage.id),
                    );
                  },
                  onTap: () {
                    if (state.isSelectionMode) {
                      context.read<CircleChatBloc>().add(
                        CircleChatMessageSelected(dbMessage.id),
                      );
                    }
                  },
                  onSelectionTap: () {
                    context.read<CircleChatBloc>().add(
                      CircleChatMessageSelected(dbMessage.id),
                    );
                  },
                  onShowFullScreenImage: _onShowFullScreenImage,
                  onPlayVideo: _onPlayVideo,
                );
              },
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _AppBarTitle extends StatelessWidget {
  final CircleModel circle;
  const _AppBarTitle({required this.circle});

  @override
  Widget build(BuildContext context) {
    final tagline = circle.tagline.trim();

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: _buildLogo(circle.icon),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                circle.name,
                style: AppTypography.bodyMedium.semiBold,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (tagline.isNotEmpty)
                Text(
                  tagline,
                  style: AppTypography.captionSmall.withColor(
                    AppColor.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogo(String iconUrl) {
    if (iconUrl.startsWith('http://') || iconUrl.startsWith('https://')) {
      return Image.network(
        iconUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain),
    );
  }
}

class MutableChatController extends InMemoryChatController {
  MutableChatController({super.messages});

  @override
  Future<void> setMessages(List<Message> messages, {bool animated = false}) async {
    final seenIds = <String>{};
    final uniqueMessages = <Message>[];
    for (final msg in messages) {
      if (msg.id.isNotEmpty && seenIds.add(msg.id)) {
        uniqueMessages.add(msg);
      }
    }

    final newIds = uniqueMessages.map((m) => m.id).toSet();
    final toRemove = this.messages.where((m) => !newIds.contains(m.id)).toList();
    for (final msg in toRemove) {
      await removeMessage(msg);
    }

    final currentIds = this.messages.map((m) => m.id).toSet();
    final toInsert = uniqueMessages.where((m) => !currentIds.contains(m.id)).toList();
    if (toInsert.isNotEmpty) {
      if (this.messages.isEmpty) {
        await insertAllMessages(toInsert);
      } else {
        for (final msg in toInsert) {
          final index = uniqueMessages.indexOf(msg);
          final insertIdx = index.clamp(0, this.messages.length);
          await insertMessage(msg, index: insertIdx);
        }
      }
    }
  }
}
