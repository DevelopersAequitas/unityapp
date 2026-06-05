import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_bloc.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_event.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_state.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_leadership_chat_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/chat_widgets/chat_input_bar.dart';
import 'package:unity/widgets/chat_widgets/chat_emoji_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/shared_widgets/unified_chat_bubble.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class CircleLeadershipChatScreen extends StatelessWidget {
  final CircleModel circle;

  const CircleLeadershipChatScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LeadershipChatBloc(
        chatService: CircleLeadershipChatService(),
        cacheService: CircleChatCacheService(),
        voiceService: VoiceRecordingService(),
      )..add(LoadLeadershipMessagesEvent(circleId: circle.id)),
      child: BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
        builder: (context, state) {
          bool isSelectionMode = false;
          int selectedCount = 0;
          if (state is LeadershipChatLoaded) {
            isSelectionMode = state.isSelectionMode;
            selectedCount = state.selectedMessageIds.length;
          }

          return Scaffold(
            backgroundColor: AppColor.chatBackground,
            appBar: SharedAppBar(
              backgroundColor: Colors.white,
              iconColor: AppColor.textPrimary,
              canShowBack: true,
              leading: isSelectionMode
                  ? IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColor.textPrimary,
                      ),
                      onPressed: () => context.read<LeadershipChatBloc>().add(
                        const LeadershipSelectionModeToggled(),
                      ),
                    )
                  : null,
              title: isSelectionMode
                  ? Text(
                      '$selectedCount selected',
                      style: AppTypography.bodyLarge.semiBold.withColor(
                        AppColor.textPrimary,
                      ),
                    )
                  : _AppBarTitle(circle: circle),
              actions: [
                if (isSelectionMode)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColor.error,
                    ),
                    onPressed: () => _showDeleteOptions(
                      context,
                      state as LeadershipChatLoaded,
                    ),
                  ),
              ],
            ),
            body: Column(
              children: [
                Expanded(child: _MessageList(circle: circle)),
                if (state is LeadershipChatLoaded &&
                    state.canSendMessage &&
                    !isSelectionMode)
                  _LeadershipChatInput(circleId: circle.id),
                if (state is LeadershipChatLoaded && !state.canSendMessage)
                  _ReadUserInfo(),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDeleteOptions(BuildContext context, LeadershipChatLoaded state) {
    final bool allMine = state.messages
        .where((m) => state.selectedMessageIds.contains(m.id))
        .every((m) => m.isMine);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColor.error),
              title: const Text('Delete for me'),
              onTap: () {
                context.read<LeadershipChatBloc>().add(
                  DeleteLeadershipMessagesEvent(
                    state.selectedMessageIds.toList(),
                    forEveryone: false,
                  ),
                );
                Navigator.pop(bottomContext);
              },
            ),
            if (allMine)
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppColor.error,
                ),
                title: const Text('Delete for everyone'),
                onTap: () {
                  context.read<LeadershipChatBloc>().add(
                    DeleteLeadershipMessagesEvent(
                      state.selectedMessageIds.toList(),
                      forEveryone: true,
                    ),
                  );
                  Navigator.pop(bottomContext);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _AppBarTitle extends StatelessWidget {
  final CircleModel circle;
  const _AppBarTitle({required this.circle});

  @override
  Widget build(BuildContext context) {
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
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(circle.name, style: AppTypography.bodyMedium.semiBold),
              Text(
                'Leadership Chat',
                style: AppTypography.captionSmall.withColor(
                  AppColor.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageList extends StatelessWidget {
  final CircleModel circle;
  const _MessageList({required this.circle});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
      builder: (context, state) {
        if (state is LeadershipChatLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColor.primary),
          );
        } else if (state is LeadershipChatError) {
          return Center(child: Text(state.message));
        } else if (state is LeadershipChatNotAuthorized) {
          return _buildNotAuthorized(context);
        } else if (state is LeadershipChatLoaded) {
          final messages = state.messages;
          if (messages.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            reverse: true,
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final message = messages[index];
              final isSelected = state.selectedMessageIds.contains(message.id);
              return _MessageBubble(
                message: message,
                isSelectionMode: state.isSelectionMode,
                isSelected: isSelected,
              );
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildNotAuthorized(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Image.asset(
                    'assets/circlelogo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Not Authorized', style: AppTypography.bodyLarge.semiBold),
            const SizedBox(height: 8),
            const Text(
              'Only leadership members of this circle can view and participate in this chat.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColor.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 48,
            color: AppColor.primary.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            'No messages yet',
            style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final CircleChatMessage message;
  final bool isSelectionMode;
  final bool isSelected;

  const _MessageBubble({
    required this.message,
    required this.isSelectionMode,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    // Map attachment if exists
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
        // Special check for audio hidden as video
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
      time: message.formattedTime(),
      isMine: message.isMine,
      senderId: message.sender.id,
      senderName: message.isMine ? null : message.sender.name,
      senderAvatar: message.isMine ? null : message.sender.profilePhotoUrl,
      senderMedal: message.isMine ? null : message.sender.medalRank,
      isRead: message.readCount > 0,
      attachments: unifiedAttachments,
      isSelectionMode: isSelectionMode,
      isSelected: isSelected,
      isLeadership: true,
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

class _LeadershipChatInput extends StatefulWidget {
  final String circleId;
  const _LeadershipChatInput({required this.circleId});

  @override
  State<_LeadershipChatInput> createState() => _LeadershipChatInputState();
}

class _LeadershipChatInputState extends State<_LeadershipChatInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _imagePicker = ImagePicker();
  bool _isEmojiPickerVisible = false;
  Offset _recordingSwipeOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onEmojiSelected(String emoji) {
    final text = _controller.text;
    final selection = _controller.selection;
    if (selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, emoji);
      _controller.text = newText;
      _controller.selection = TextSelection.collapsed(
        offset: selection.start + emoji.length,
      );
    } else {
      _controller.text = text + emoji;
    }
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
              title: 'Edit Leadership Media',
            ),
          ),
        );
        if (!mounted) return;
        if (result != null && result['success'] == true) {
          context.read<LeadershipChatBloc>().add(
            LeadershipFilesPickedEvent([result['file'] as File]),
          );
        }
      }
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _imagePicker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      if (!mounted) return;
      final result = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (context) => ImageEditorScreen(
            imageFile: File(photo.path),
            editType: ImageEditType.chatMedia,
            title: 'Edit Leadership Media',
          ),
        ),
      );
      if (!mounted) return;
      if (result != null && result['success'] == true) {
        context.read<LeadershipChatBloc>().add(
          LeadershipFilesPickedEvent([result['file'] as File]),
        );
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      if (!mounted) return;
      context.read<LeadershipChatBloc>().add(
        LeadershipFilesPickedEvent([File(video.path)]),
      );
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
              Text(
                'Share Content (Leaders)',
                style: AppTypography.title.semiBold,
              ),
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

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
      builder: (context, state) {
        if (state is! LeadershipChatLoaded) return const SizedBox.shrink();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChatInputBar(
              messageController: _controller,
              focusNode: _focusNode,
              selectedFiles: state.selectedFiles,
              isRecordingVoice: state.isRecordingVoice,
              isEmojiPickerVisible: _isEmojiPickerVisible,
              isBlockedByMe: false,
              hasBlockedMe: false,
              onUnblock: () {},
              onToggleEmoji: () {
                setState(() {
                  _isEmojiPickerVisible = !_isEmojiPickerVisible;
                  if (_isEmojiPickerVisible) {
                    _focusNode.unfocus();
                  } else {
                    _focusNode.requestFocus();
                  }
                });
              },
              onShowAttachments: _showAttachmentOptions,
              onTakePhoto: _takePhoto,
              onSend: () {
                final text = _controller.text.trim();
                context.read<LeadershipChatBloc>().add(
                  SendLeadershipMessageEvent(
                    circleId: widget.circleId,
                    text: text,
                    files: state.selectedFiles,
                  ),
                );
                _controller.clear();
                setState(() => _isEmojiPickerVisible = false);
              },
              onToggleVoice: () {
                if (state.isRecordingVoice) {
                  context.read<LeadershipChatBloc>().add(
                    const LeadershipVoiceRecordingStoppedEvent(),
                  );
                } else {
                  context.read<LeadershipChatBloc>().add(
                    const LeadershipVoiceRecordingStartedEvent(),
                  );
                }
              },
              onRemoveFile: (index) => context.read<LeadershipChatBloc>().add(
                LeadershipFileRemovedEvent(index),
              ),
              recordingDuration: state.recordingDurationSeconds,
              recordingSwipeOffset: _recordingSwipeOffset,
              onRecordingDragUpdate: (details) {
                setState(() {
                  _recordingSwipeOffset = Offset(
                    (_recordingSwipeOffset.dx + details.delta.dx).clamp(
                      0.0,
                      200.0,
                    ),
                    0,
                  );
                });
              },
              onRecordingDragEnd: (details) {
                if (_recordingSwipeOffset.dx > 80) {
                  context.read<LeadershipChatBloc>().add(
                    const LeadershipVoiceRecordingCancelledEvent(),
                  );
                }
                setState(() => _recordingSwipeOffset = Offset.zero);
              },
            ),
            if (_isEmojiPickerVisible)
              ChatEmojiPicker(onEmojiSelected: _onEmojiSelected),
          ],
        );
      },
    );
  }
}

class _ReadUserInfo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: const SafeArea(
        child: Text(
          'You can only read messages in this group.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColor.textSecondary, fontSize: 12),
        ),
      ),
    );
  }
}
