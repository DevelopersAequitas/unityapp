import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_bloc.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_event.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_leadership_chat_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/widgets/circle_chat_widget/circle_chat_inputbar.dart';
import 'package:unity/widgets/chat_widgets/chat_emoji_picker.dart';
import 'package:unity/widgets/voice_message_player.dart';
import 'package:unity/widgets/optimized_video_player.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:photo_view/photo_view.dart';
import 'package:unity/screen/image_editor_screen.dart';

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
            backgroundColor: const Color(0xFFF8FAFC),
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColor.textPrimary, size: 20),
                onPressed: () {
                  if (isSelectionMode) {
                    context.read<LeadershipChatBloc>().add(const LeadershipSelectionModeToggled());
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
              titleSpacing: 0,
              title: isSelectionMode 
                ? Text('$selectedCount selected', style: AppTypography.bodyLarge.semiBold)
                : _AppBarTitle(circle: circle),
              actions: [
                if (isSelectionMode)
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColor.error),
                    onPressed: () => _showDeleteOptions(context, state as LeadershipChatLoaded),
                  ),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: _MessageList(circle: circle),
                ),
                if (state is LeadershipChatLoaded && state.canSendMessage && !isSelectionMode)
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
                  DeleteLeadershipMessagesEvent(state.selectedMessageIds.toList(), forEveryone: false)
                );
                Navigator.pop(bottomContext);
              },
            ),
            if (allMine)
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: AppColor.error),
                title: const Text('Delete for everyone'),
                onTap: () {
                  context.read<LeadershipChatBloc>().add(
                    DeleteLeadershipMessagesEvent(state.selectedMessageIds.toList(), forEveryone: true)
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
              Text('Leadership Chat', style: AppTypography.captionSmall.withColor(AppColor.textSecondary)),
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
          return const Center(child: CircularProgressIndicator(color: AppColor.primary));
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
                color: AppColor.primary.withOpacity(0.1),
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
          Icon(Icons.chat_bubble_outline_rounded, size: 48, color: AppColor.primary.withOpacity(0.2)),
          const SizedBox(height: 16),
          Text('No messages yet', style: AppTypography.bodyMedium.withColor(AppColor.textSecondary)),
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
    final bool isMe = message.isMine;

    return GestureDetector(
      onLongPress: () {
        context.read<LeadershipChatBloc>().add(LeadershipSelectionModeToggled(message.id));
      },
      onTap: () {
        if (isSelectionMode) {
          context.read<LeadershipChatBloc>().add(LeadershipMessageSelected(message.id));
        }
      },
      child: Container(
        color: isSelected ? AppColor.primary.withOpacity(0.1) : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
               _Avatar(url: message.sender.profilePhotoUrl),
               const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 2),
                      child: Text(message.sender.name, style: AppTypography.captionSmall.semiBold.withColor(AppColor.primary)),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isMe ? AppColor.primary : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMe ? 16 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: _buildMessageContent(context, isMe),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.formattedTime(),
                    style: AppTypography.captionSmall.withColor(AppColor.textSecondary).copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
            if (isMe) const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context, bool isMe) {
    if (message.messageType == 'image') {
      return _buildImageContent(context);
    } else if (message.messageType == 'audio' || message.messageType == 'voice_note') {
      return _buildVoiceContent();
    } else if (message.messageType == 'video') {
      return _buildVideoContent(context);
    }
    return Text(
      message.messageText,
      style: AppTypography.bodyMedium.withColor(isMe ? Colors.white : AppColor.textPrimary),
    );
  }

  Widget _buildImageContent(BuildContext context) {
    final url = message.attachment ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _showFullScreenImage(context, url),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              height: 200,
              width: 200,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 50),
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
    final url = message.attachment ?? '';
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
                width: 200,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.video_library_outlined, size: 40, color: Colors.grey),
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
    return VoiceMessagePlayer(
      audioUrl: message.attachment ?? '',
      duration: "0:00",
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
      _controller.selection = TextSelection.collapsed(offset: selection.start + emoji.length);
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
        if (result != null && result['success'] == true) {
          context.read<LeadershipChatBloc>().add(LeadershipFilesPickedEvent([result['file'] as File]));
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
      if (result != null && result['success'] == true) {
        context.read<LeadershipChatBloc>().add(LeadershipFilesPickedEvent([result['file'] as File]));
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      context.read<LeadershipChatBloc>().add(LeadershipFilesPickedEvent([File(video.path)]));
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
              Text('Share Content (Leaders)', style: AppTypography.title.semiBold),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildOption(Icons.photo_library, 'Gallery', Colors.purple, () {
                    Navigator.pop(bCtx);
                    _pickImageFromGallery();
                  }),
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
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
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
            CircleChatInputBar(
              messageController: _controller,
              focusNode: _focusNode,
              selectedFiles: state.selectedFiles,
              isRecordingVoice: state.isRecordingVoice,
              isEmojiPickerVisible: _isEmojiPickerVisible,
              onToggleEmoji: () {
                setState(() {
                  _isEmojiPickerVisible = !_isEmojiPickerVisible;
                  if (_isEmojiPickerVisible) _focusNode.unfocus();
                  else _focusNode.requestFocus();
                });
              },
              onShowAttachments: _showAttachmentOptions,
              onTakePhoto: _takePhoto,
              onSend: () {
                final text = _controller.text.trim();
                context.read<LeadershipChatBloc>().add(
                  SendLeadershipMessageEvent(circleId: widget.circleId, text: text, files: state.selectedFiles),
                );
                _controller.clear();
                setState(() => _isEmojiPickerVisible = false);
              },
              onToggleVoice: () {
                if (state.isRecordingVoice) {
                  context.read<LeadershipChatBloc>().add(const LeadershipVoiceRecordingStoppedEvent());
                } else {
                  context.read<LeadershipChatBloc>().add(const LeadershipVoiceRecordingStartedEvent());
                }
              },
              onRemoveFile: (index) => context.read<LeadershipChatBloc>().add(LeadershipFileRemovedEvent(index)),
              recordingDuration: state.recordingDurationSeconds,
              recordingSwipeOffset: _recordingSwipeOffset,
              onRecordingDragUpdate: (details) {
                setState(() {
                  _recordingSwipeOffset = Offset((_recordingSwipeOffset.dx + details.delta.dx).clamp(0.0, 200.0), 0);
                });
              },
              onRecordingDragEnd: (details) {
                if (_recordingSwipeOffset.dx > 80) {
                  context.read<LeadershipChatBloc>().add(const LeadershipVoiceRecordingCancelledEvent());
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

class _Avatar extends StatelessWidget {
  final String? url;
  const _Avatar({this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        shape: BoxShape.circle,
        image: url != null ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover) : null,
      ),
      child: url == null ? const Icon(Icons.person, size: 16, color: Colors.grey) : null,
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

IconData _getIcon(String iconName) {
  switch (iconName.toLowerCase()) {
    case 'design': return Icons.palette_rounded;
    case 'flame': return Icons.local_fire_department_rounded;
    case 'nature': return Icons.terrain_rounded;
    case 'project': return Icons.rocket_launch_rounded;
    case 'book': return Icons.menu_book_rounded;
    default: return Icons.groups_rounded;
  }
}
