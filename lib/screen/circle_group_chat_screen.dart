import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/bloc/circle_chat/circle_chat_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/widgets/circle_chat_widget/circle_chat_inputbar.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/widgets/chat_widgets/chat_emoji_picker.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/widgets/voice_message_player.dart';
import 'package:unity/widgets/optimized_video_player.dart';
import 'package:photo_view/photo_view.dart';
import 'package:unity/widgets/rank_badge_widget.dart';

class CircleGroupChatScreen extends StatelessWidget {
  final CircleModel circle;
  const CircleGroupChatScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CircleChatBloc(
        chatService: CircleChatService(),
        voiceService: VoiceRecordingService(),
        cacheService: CircleChatCacheService(),
      )..add(LoadCircleMessagesEvent(circleId: circle.id)),
      child: BlocBuilder<CircleChatBloc, CircleChatState>(
        builder: (context, state) {
          final isSelectionMode = state is CircleChatLoaded && state.isSelectionMode;
          final selectedCount = state is CircleChatLoaded ? state.selectedMessageIds.length : 0;

          return Scaffold(
            backgroundColor: const Color(0xFFF0F2F5),
            appBar: SharedAppBar(
              title: isSelectionMode
                  ? Text('$selectedCount selected', style: AppTypography.bodyMedium.semiBold)
                  : _AppBarTitle(circle: circle),
              canShowBack: true,
              leading: isSelectionMode
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => context.read<CircleChatBloc>().add(const CircleChatSelectionModeToggled()),
                    )
                  : null,
              actions: isSelectionMode
                  ? [
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: selectedCount > 0
                            ? () => _showDeleteOptions(context, state as CircleChatLoaded)
                            : null,
                      ),
                    ]
                  : null,
            ),
            body: Column(
              children: [
                Expanded(child: _MessageList(circleId: circle.id)),
                if (!isSelectionMode) _CircleChatInput(circleId: circle.id),
              ],
            ),
          );
        },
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
                title: Text('Delete for me (${state.selectedMessageIds.length})'),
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
              // Only allow delete for everyone if all selected messages are mine
              if (state.messages
                  .where((m) => state.selectedMessageIds.contains(m.id))
                  .every((m) => m.isMine))
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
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
            color: AppColor.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.asset(
                'assets/circlelogo.png',
                fit: BoxFit.contain,
              ),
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
                circle.tagline,
                style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageList extends StatefulWidget {
  final String circleId;
  const _MessageList({required this.circleId});

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  final ScrollController _scrollController = ScrollController();

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<CircleChatBloc>().state;
      if (state is CircleChatLoaded) {
        context.read<CircleChatBloc>().add(
          LoadMoreCircleMessagesEvent(circleId: widget.circleId),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CircleChatBloc, CircleChatState>(
      listener: (context, state) {
        if (state is CircleChatLoaded && state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error!), backgroundColor: Colors.red),
          );
        }
      },
      builder: (context, state) {
        if (state is CircleChatLoading)
          return const Center(child: CircularProgressIndicator());
        if (state is CircleChatError)
          return _ErrorState(circleId: widget.circleId, message: state.message);
        if (state is CircleChatLoaded) {
          if (state.messages.isEmpty) return const _EmptyState();
          return ListView.builder(
            controller: _scrollController,
            reverse: true, // Newest messages at the bottom
            padding: const EdgeInsets.all(16),
            itemCount: state.hasReachedMax ? state.messages.length : state.messages.length + 1,
            itemBuilder: (ctx, i) {
              if (i >= state.messages.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              final message = state.messages[i];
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

}

class _MessageBubble extends StatelessWidget {
  final CircleChatMessage message;
  final bool isSelectionMode;
  final bool isSelected;

  const _MessageBubble({
    required this.message,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMe = message.isMine;
    return GestureDetector(
      onLongPress: () {
        if (!isSelectionMode) {
          context.read<CircleChatBloc>().add(CircleChatSelectionModeToggled(message.id));
        }
      },
      onTap: () {
        if (isSelectionMode) {
          context.read<CircleChatBloc>().add(CircleChatMessageSelected(message.id));
        }
      },
      child: Container(
        color: isSelected ? AppColor.primary.withOpacity(0.1) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(
                  isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: isSelected ? AppColor.primary : Colors.grey,
                  size: 20,
                ),
              ),
            Expanded(
              child: Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  decoration: BoxDecoration(
                    color: isMe ? const Color(0xFFE7FFDB) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  message.sender.name,
                                  style: AppTypography.captionSmall.semiBold.withColor(
                                    AppColor.primary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              RankBadgeWidget(rank: message.sender.medalRank, size: 24, padding: 4),
                            ],
                          ),
                        ),
                      _buildMessageContent(context),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            message.formattedTime(),
                            style: AppTypography.captionSmall
                                .withColor(AppColor.textSecondary)
                                .copyWith(fontSize: 10),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 4),
                            Icon(
                              message.readCount > 0 ? Icons.done_all : Icons.done,
                              size: 14,
                              color: message.readCount > 0 ? Colors.blue : Colors.grey,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context) {
    final attachment = message.attachment?.toLowerCase() ?? '';
    final isAudio = message.messageType == 'voice' || 
                    message.messageType == 'audio' || 
                    message.messageType == 'voice_note' ||
                    attachment.endsWith('.m4a') ||
                    attachment.endsWith('.mp3') ||
                    attachment.endsWith('.wav') ||
                    attachment.endsWith('.aac') ||
                    attachment.endsWith('.opus') ||
                    (attachment.endsWith('.mp4') && (attachment.contains('audio') || attachment.contains('voice')));

    switch (message.messageType) {
      case 'image':
      case 'photo':
        return _buildImageContent(context);
      case 'video':
        if (isAudio) return _buildVoiceContent();
        return _buildVideoContent(context);
      case 'voice':
      case 'audio':
      case 'voice_note':
        return _buildVoiceContent();
      default:
        if (isAudio) return _buildVoiceContent();
        // If it's unknown but has attachment, it might be an image
        if (message.attachment != null && message.attachment!.isNotEmpty) {
          return _buildImageContent(context);
        }
        return Text(message.messageText, style: AppTypography.bodyMedium);
    }
  }

  Widget _buildImageContent(BuildContext context) {
    final url = MediaUrlUtils.resolveMediaUrl(message.attachment);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _showFullScreenImage(context, url),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (ctx, _, __) =>
                  const Icon(Icons.broken_image, size: 50),
            ),
          ),
        ),
        if (message.messageText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(message.messageText, style: AppTypography.bodyMedium),
          ),
      ],
    );
  }

  Widget _buildVideoContent(BuildContext context) {
    final url = MediaUrlUtils.resolveMediaUrl(message.attachment);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _playVideo(context, url),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.video_library_outlined,
                  size: 40,
                  color: Colors.grey,
                ),
              ),
              const CircleAvatar(
                backgroundColor: Colors.white70,
                child: Icon(Icons.play_arrow, color: Colors.black87),
              ),
            ],
          ),
        ),
        if (message.messageText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(message.messageText, style: AppTypography.bodyMedium),
          ),
      ],
    );
  }

  Widget _buildVoiceContent() {
    final url = MediaUrlUtils.resolveMediaUrl(message.attachment);
    return VoiceMessagePlayer(
      audioUrl: url,
      duration: "0:00", // We could calculate this from backend if available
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

class _CircleChatInput extends StatefulWidget {
  final String circleId;
  const _CircleChatInput({required this.circleId});

  @override
  State<_CircleChatInput> createState() => _CircleChatInputState();
}

class _CircleChatInputState extends State<_CircleChatInput> {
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
              title: 'Edit Chat Media',
            ),
          ),
        );
        if (result != null && result['success'] == true) {
          context.read<CircleChatBloc>().add(FilesPickedEvent([result['file'] as File]));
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
            title: 'Edit Chat Media',
          ),
        ),
      );
      if (result != null && result['success'] == true) {
        context.read<CircleChatBloc>().add(FilesPickedEvent([result['file'] as File]));
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      context.read<CircleChatBloc>().add(FilesPickedEvent([File(video.path)]));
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

  void _showLinkInputDialog() {
    final linkController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Share Link'),
        content: TextField(
          controller: linkController,
          decoration: const InputDecoration(hintText: 'https://example.com'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final link = linkController.text.trim();
              if (link.isNotEmpty) {
                context.read<CircleChatBloc>().add(
                  SendCircleMessageEvent(circleId: widget.circleId, text: link),
                );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Share'),
          ),
        ],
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
            backgroundColor: color.withOpacity(0.1),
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
    return BlocBuilder<CircleChatBloc, CircleChatState>(
      builder: (context, state) {
        if (state is! CircleChatLoaded) return const SizedBox.shrink();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleChatInputBar(
              messageController: _controller,
              focusNode: _focusNode,
              selectedFiles: state.selectedFiles,
              isRecordingVoice: state.isRecordingVoice,
              isEmojiPickerVisible: _isEmojiPickerVisible,
              onToggleEmoji: () {
                setState(() {
                  _isEmojiPickerVisible = !_isEmojiPickerVisible;
                  if (_isEmojiPickerVisible)
                    _focusNode.unfocus();
                  else
                    _focusNode.requestFocus();
                });
              },
              onShowAttachments: _showAttachmentOptions,
              onTakePhoto: _takePhoto,
              onSend: () {
                final text = _controller.text.trim();
                context.read<CircleChatBloc>().add(
                  SendCircleMessageEvent(circleId: widget.circleId, text: text),
                );
                _controller.clear();
                setState(() => _isEmojiPickerVisible = false);
              },
              onToggleVoice: () {
                if (state.isRecordingVoice) {
                  context.read<CircleChatBloc>().add(
                    const VoiceRecordingStoppedEvent(),
                  );
                } else {
                  context.read<CircleChatBloc>().add(
                    const VoiceRecordingStartedEvent(),
                  );
                }
              },
              onRemoveFile: (index) =>
                  context.read<CircleChatBloc>().add(FileRemovedEvent(index)),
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
                  context.read<CircleChatBloc>().add(
                    const VoiceRecordingCancelledEvent(),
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

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

class _ErrorState extends StatelessWidget {
  final String circleId;
  final String message;
  const _ErrorState({required this.circleId, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message),
          TextButton(
            onPressed: () => context.read<CircleChatBloc>().add(
              LoadCircleMessagesEvent(circleId: circleId),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'No messages yet',
        style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
      ),
    );
  }
}
