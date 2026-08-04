import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:unity/services/auth_storage.dart';

import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_remote_datasource.dart';
import 'package:unity/features/leadership_chat/data/repositories_impl/leadership_chat_repository_impl.dart';
import 'package:unity/features/leadership_chat/domain/usecases/get_leadership_messages.dart';
import 'package:unity/features/leadership_chat/domain/usecases/leadership_chat_usecases.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_cache_service.dart';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/unified_chat_bubble.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class LeadershipChatScreen extends StatelessWidget {
  final CircleModel circle;

  const LeadershipChatScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();
    final remoteDataSource = LeadershipChatRemoteDataSourceImpl(apiService);
    final repository = LeadershipChatRepositoryImpl(remoteDataSource);
    final cacheService = LeadershipChatCacheService();

    return BlocProvider(
      create: (context) => LeadershipChatBloc(
        getMessages: GetLeadershipMessages(repository),
        sendMessage: SendLeadershipMessage(repository),
        deleteMessages: DeleteLeadershipMessages(repository),
        markAsRead: MarkLeadershipMessagesAsRead(repository),
        voiceService: VoiceRecordingService(),
        cacheService: cacheService,
      )..add(LoadLeadershipMessagesEvent(circleId: circle.id)),
      child: _LeadershipChatContent(circle: circle),
    );
  }
}

class _LeadershipChatContent extends StatefulWidget {
  final CircleModel circle;
  const _LeadershipChatContent({required this.circle});

  @override
  State<_LeadershipChatContent> createState() => _LeadershipChatContentState();
}

class _LeadershipChatContentState extends State<_LeadershipChatContent> {
  final ImagePicker _imagePicker = ImagePicker();
  final ApiService _apiService = ApiService();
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
        context.read<LeadershipChatBloc>().add(
          SendLeadershipMessageEvent(
            circleId: widget.circle.id,
            text: '[Image]',
          ),
        );

        final remote = LeadershipChatRemoteDataSourceImpl(_apiService);
        await remote.sendMessage(
          widget.circle.id,
          '',
          files: [File(image.path)],
        );

        if (!mounted) return;
        context.read<LeadershipChatBloc>().add(
          LoadLeadershipMessagesEvent(circleId: widget.circle.id),
        );
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      if (!mounted) return;
      context.read<LeadershipChatBloc>().add(
        SendLeadershipMessageEvent(circleId: widget.circle.id, text: '[Video]'),
      );

      final remote = LeadershipChatRemoteDataSourceImpl(_apiService);
      await remote.sendMessage(widget.circle.id, '', files: [File(video.path)]);

      if (!mounted) return;
      context.read<LeadershipChatBloc>().add(
        LoadLeadershipMessagesEvent(circleId: widget.circle.id),
      );
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _imagePicker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      if (!mounted) return;
      context.read<LeadershipChatBloc>().add(
        SendLeadershipMessageEvent(circleId: widget.circle.id, text: '[Photo]'),
      );

      final remote = LeadershipChatRemoteDataSourceImpl(_apiService);
      await remote.sendMessage(widget.circle.id, '', files: [File(photo.path)]);

      if (!mounted) return;
      context.read<LeadershipChatBloc>().add(
        LoadLeadershipMessagesEvent(circleId: widget.circle.id),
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

  void _showDeleteOptions(BuildContext context, LeadershipChatLoaded state) {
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
                  context.read<LeadershipChatBloc>().add(
                    DeleteLeadershipMessagesEvent(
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
                    context.read<LeadershipChatBloc>().add(
                      DeleteLeadershipMessagesEvent(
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

  Message _mapToChatTypesMessage(LeadershipMessage msg) {
    return Message.text(
      id: msg.id,
      authorId: msg.senderId,
      text: msg.messageText,
      createdAt: msg.createdAt,
      metadata: {'dbMessage': msg},
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
      builder: (context, state) {
        final isSelectionMode =
            state is LeadershipChatLoaded && state.isSelectionMode;
        final selectedCount = state is LeadershipChatLoaded
            ? state.selectedMessageIds.length
            : 0;

        return PopScope(
          canPop: !isSelectionMode,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (isSelectionMode) {
              context.read<LeadershipChatBloc>().add(
                const LeadershipSelectionModeToggled(),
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
                      onPressed: () => context.read<LeadershipChatBloc>().add(
                        const LeadershipSelectionModeToggled(),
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

  Widget _buildBody(LeadershipChatState state) {
    if (state is LeadershipChatLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is LeadershipChatNotAuthorized ||
        (state is LeadershipChatError && state.message.contains('403'))) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColor.secondary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 48,
                  color: AppColor.secondary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Leadership Access Only',
                style: AppTypography.title.semiBold.copyWith(
                  color: AppColor.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'This chat is reserved for Circle Directors, Founders, and Leadership Members.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    if (state is LeadershipChatError) {
      return ErrorStateView(
        onRetry: () => context.read<LeadershipChatBloc>().add(
          LoadLeadershipMessagesEvent(circleId: widget.circle.id),
        ),
      );
    }
    if (state is LeadershipChatLoaded) {
      final currentUserId = _currentUserId.isNotEmpty
          ? _currentUserId
          : state.messages
                .firstWhere(
                  (m) => m.isMine,
                  orElse: () =>
                      LeadershipMessage(
                            id: '',
                            circleId: '',
                            messageType: '',
                            messageText: '',
                            senderId: '',
                            senderName: '',
                            isMine: true,
                            createdAt: DateTime.now(),
                          )
                          as dynamic,
                )
                .senderId;

      final sortedDbMessages = List<LeadershipMessage>.from(state.messages)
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
        key: ValueKey('leadership_chat_${widget.circle.id}'),
        currentUserId: currentUserId,
        resolveUser: (userId) async {
          final msg = state.messages.firstWhere(
            (m) => m.senderId == userId,
            orElse: () => state.messages.first,
          );
          return User(
            id: userId,
            name: msg.senderName,
            imageSource: msg.senderProfilePhoto,
          );
        },
        chatController: _chatController,
        onMessageSend: (text) {
          context.read<LeadershipChatBloc>().add(
            SendLeadershipMessageEvent(circleId: widget.circle.id, text: text),
          );
        },
        onAttachmentTap: state.canSendMessage ? _showAttachmentOptions : null,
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
                final LeadershipMessage? dbMessage =
                    message.metadata?['dbMessage'] as LeadershipMessage?;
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

                return UnifiedChatBubble(
                  id: dbMessage.id,
                  content: dbMessage.messageText,
                  time:
                      '${dbMessage.createdAt.hour.toString().padLeft(2, '0')}:${dbMessage.createdAt.minute.toString().padLeft(2, '0')}',
                  isMine: dbMessage.isMine,
                  senderId: dbMessage.senderId,
                  senderName: dbMessage.senderName,
                  senderAvatar: dbMessage.senderProfilePhoto,
                  attachments: unifiedAttachments,
                  isSelectionMode: state.isSelectionMode,
                  isSelected: state.selectedMessageIds.contains(dbMessage.id),
                  onLongPress: () {
                    context.read<LeadershipChatBloc>().add(
                      LeadershipSelectionModeToggled(dbMessage.id),
                    );
                  },
                  onTap: () {
                    if (state.isSelectionMode) {
                      context.read<LeadershipChatBloc>().add(
                        LeadershipMessageSelected(dbMessage.id),
                      );
                    }
                  },
                  onSelectionTap: () {
                    context.read<LeadershipChatBloc>().add(
                      LeadershipMessageSelected(dbMessage.id),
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
            color: AppColor.secondary.withValues(alpha: 0.1),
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
                '${circle.name} (Leaders)',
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
        errorBuilder: (_, __, ___) => Padding(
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
