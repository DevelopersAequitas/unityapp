import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart' hide ChatState;
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/bloc/circle_chat/circle_chat_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/models/chat_models.dart' as model;
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/screen/chat_screen.dart' show SafeTextEditingController, AudioBubblePlayer;
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';


class CircleChatScreen extends StatelessWidget {
  final CircleModel circle;
  final bool initialIsLeadership;
  const CircleChatScreen({
    super.key,
    required this.circle,
    this.initialIsLeadership = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CircleChatBloc>(
      create: (context) => CircleChatBloc(
        chatService: ChatService(),
        voiceRecordingService: VoiceRecordingService(),
        circleId: circle.id,
        initialIsLeadership: initialIsLeadership,
      )..add(CircleChatStarted(circle.id)),
      child: _CircleChatRoomView(circle: circle),
    );
  }
}

class _CircleChatRoomView extends StatefulWidget {
  final CircleModel circle;
  const _CircleChatRoomView({required this.circle});

  @override
  State<_CircleChatRoomView> createState() => _CircleChatRoomViewState();
}

class _CircleChatRoomViewState extends State<_CircleChatRoomView> {
  final AutoScrollController _scrollController = AutoScrollController();
  final SafeTextEditingController _textController = SafeTextEditingController();
  final AuthStorage _authStorage = AuthStorage();
  String _currentUserId = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    
    try {
      final profileState = context.read<ProfileBloc>().state;
      if (profileState is ProfileSuccess) {
        _currentUserId = profileState.profile.id;
      }
    } catch (_) {}

    _authStorage.getUserId().then((id) {
      if (mounted && id != null && id.isNotEmpty) {
        setState(() {
          _currentUserId = id;
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
    _textController.forceDispose();
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      context.read<CircleChatBloc>().add(CircleLoadMoreMessages());
    }
  }

  types.Message _mapToFlyerMessage(model.ChatMessage msg) {
    final authorId = msg.senderId == 'me' ? _currentUserId : msg.senderId;
    final isMe = authorId == _currentUserId;

    final author = types.User(
      id: authorId,
      firstName: isMe ? 'You' : (msg.sender?.displayName ?? 'User'),
      imageUrl: isMe
          ? null
          : (msg.sender?.profilePhotoUrl != null && msg.sender!.profilePhotoUrl!.isNotEmpty
              ? MediaUrlUtils.resolveMediaUrl(msg.sender!.profilePhotoUrl!)
              : null),
    );

    final timestamp = msg.createdAt.millisecondsSinceEpoch;

    if (msg.id.startsWith('temp-') && msg.content == '[Sending media...]') {
      return types.CustomMessage(
        id: msg.id,
        author: author,
        createdAt: timestamp,
        metadata: const {'type': 'sending_media'},
      );
    }

    if (msg.attachments.isNotEmpty) {
      final att = msg.attachments.first;
      final fullUrl = ChatService().getAttachmentUrl(att.url);
      if (att.isImage) {
        return types.ImageMessage(
          id: msg.id,
          author: author,
          createdAt: timestamp,
          uri: fullUrl,
          name: att.name,
          size: att.size,
        );
      } else if (att.isAudio) {
        return types.AudioMessage(
          id: msg.id,
          author: author,
          createdAt: timestamp,
          uri: fullUrl,
          name: att.name,
          size: att.size,
          duration: const Duration(seconds: 0),
        );
      } else {
        return types.FileMessage(
          id: msg.id,
          author: author,
          createdAt: timestamp,
          uri: fullUrl,
          name: att.name,
          size: att.size,
          mimeType: att.mime,
        );
      }
    }

    return types.TextMessage(
      id: msg.id,
      author: author,
      createdAt: timestamp,
      text: msg.content,
    );
  }

  Future<void> _handleImageSelection() async {
    final picker = ImagePicker();
    final result = await picker.pickImage(
      imageQuality: 70,
      maxWidth: 1440,
      source: ImageSource.gallery,
    );

    if (result != null && mounted) {
      context.read<CircleChatBloc>().add(CircleFilesPicked([File(result.path)]));
      context.read<CircleChatBloc>().add(const CircleMessageSent(''));
    }
  }

  Future<void> _handleCameraSelection() async {
    final picker = ImagePicker();
    final result = await picker.pickImage(
      imageQuality: 70,
      maxWidth: 1440,
      source: ImageSource.camera,
    );

    if (result != null && mounted) {
      context.read<CircleChatBloc>().add(CircleFilesPicked([File(result.path)]));
      context.read<CircleChatBloc>().add(const CircleMessageSent(''));
    }
  }

  void _showAttachmentMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (bCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColor.primary),
              title: const Text('Photo Gallery'),
              onTap: () {
                Navigator.pop(bCtx);
                _handleImageSelection();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColor.primary),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(bCtx);
                _handleCameraSelection();
              },
            ),
            ListTile(
              leading: const Icon(Icons.mic_rounded, color: AppColor.primary),
              title: const Text('Voice Note'),
              onTap: () {
                Navigator.pop(bCtx);
                context.read<CircleChatBloc>().add(const CircleVoiceRecordingStarted());
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onMessageLongPress(BuildContext context, types.Message message) {
    final chatBloc = context.read<CircleChatBloc>();
    final chatState = chatBloc.state;
    final isMine = message.author.id == _currentUserId;

    showModalBottomSheet(
      context: context,
      builder: (bCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              title: const Text('Delete for Me'),
              onTap: () {
                Navigator.pop(bCtx);
                final originalMsg = chatState.messages.firstWhere((m) => m.id == message.id);
                chatBloc.add(CircleBulkDeleteMessages([originalMsg], false));
              },
            ),
            if (isMine)
              ListTile(
                leading: const Icon(Icons.delete_forever_rounded, color: Colors.red),
                title: const Text('Delete for Everyone'),
                onTap: () {
                  Navigator.pop(bCtx);
                  final originalMsg = chatState.messages.firstWhere((m) => m.id == message.id);
                  chatBloc.add(CircleBulkDeleteMessages([originalMsg], true));
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSendingMediaBubble(bool isMine) {
    final bubbleColor = isMine ? AppColor.primary : AppColor.chatReceivedBubble;
    final textColor = isMine ? Colors.white70 : AppColor.textSecondary;
    final iconColor = isMine ? Colors.white : AppColor.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isMine ? 16 : 4),
          bottomRight: Radius.circular(isMine ? 4 : 16),
        ),
      ),
      constraints: const BoxConstraints(maxWidth: 240),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(iconColor),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Sending attachment...',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isMine ? Colors.white : AppColor.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Uploading files',
                  style: TextStyle(fontSize: 11, color: textColor),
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
    return BlocBuilder<CircleChatBloc, CircleChatState>(
      builder: (context, state) {
        return Scaffold(
          appBar: SharedAppBar(
            title: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CircleDetailsScreen(circle: widget.circle),
                  ),
                );
              },
              child: Row(
                children: [
                  AppAvatarSizes.createWithFallback(
                    imageUrl: widget.circle.icon,
                    userName: widget.circle.name,
                    size: 18, // matches 36px diameter
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                widget.circle.name,
                                style: AppTypography.appBarTitle.withColor(AppColor.textPrimary).copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (state.isLeadership) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.shield_rounded,
                                color: Color(0xFFD4AF37), // Gold shield
                                size: 16,
                              ),
                            ],
                          ],
                        ),
                        Text(
                          state.isLeadership
                              ? 'Leadership Chat (Leaders only)'
                              : (widget.circle.tagline.isNotEmpty
                                  ? widget.circle.tagline
                                  : 'General Group Chat'),
                          style: AppTypography.caption.copyWith(
                            color: state.isLeadership ? const Color(0xFFC5A059) : AppColor.textSecondary,
                            fontSize: 11,
                            fontWeight: state.isLeadership ? FontWeight.bold : FontWeight.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: _buildChatBody(context, state),
        );
      },
    );
  }

  Widget _buildChatBody(BuildContext context, CircleChatState state) {
    if (state.status == CircleChatStatus.loading) {
      return Center(
        child: CircularProgressIndicator(
          color: state.isLeadership ? const Color(0xFFC5A059) : AppColor.primary,
        ),
      );
    }

    if (state.status == CircleChatStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(state.error ?? 'An error occurred loading circle messages.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.read<CircleChatBloc>().add(CircleChatStarted(widget.circle.id)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final flyerMessages = state.messages.map(_mapToFlyerMessage).toList();
    if (state.isFetchingMore) {
      flyerMessages.add(
        types.CustomMessage(
          id: 'load-more-indicator',
          author: const types.User(id: 'system'),
          createdAt: DateTime.now().millisecondsSinceEpoch,
          metadata: const {'type': 'load_more_indicator'},
        ),
      );
    }

    return Chat(
      scrollController: _scrollController,
      messages: flyerMessages,
      onSendPressed: (types.PartialText partialText) {
        context.read<CircleChatBloc>().add(CircleMessageSent(partialText.text));
      },
      onAttachmentPressed: () => _showAttachmentMenu(context),
      onMessageLongPress: (context, msg) => _onMessageLongPress(context, msg),
      user: types.User(id: _currentUserId),
      showUserNames: false,
      showUserAvatars: true,
      avatarBuilder: (types.User author) {
        return GestureDetector(
          onTap: () {
            final userId = author.id;
            if (userId.isNotEmpty) {
              if (userId == _currentUserId) {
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
                    builder: (context) => MemberProfileScreen(memberId: userId),
                  ),
                );
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AppAvatarSizes.createWithFallback(
              imageUrl: author.imageUrl,
              userName: author.firstName,
              size: AppAvatarSizes.medium,
            ),
          ),
        );
      },
      inputOptions: InputOptions(
        textEditingController: _textController,
      ),
      customMessageBuilder: (types.Message message, {required int messageWidth}) {
        if (message is types.CustomMessage) {
          if (message.metadata?['type'] == 'sending_media') {
            final isMine = message.author.id == _currentUserId;
            return _buildSendingMediaBubble(isMine);
          }
          if (message.metadata?['type'] == 'load_more_indicator') {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(
                  color: state.isLeadership ? const Color(0xFFC5A059) : AppColor.primary,
                  strokeWidth: 2.5,
                ),
              ),
            );
          }
        }
        return const SizedBox.shrink();
      },
      audioMessageBuilder: (types.AudioMessage message, {required int messageWidth}) {
        return AudioBubblePlayer(
          audioUrl: message.uri,
          isSender: message.author.id == _currentUserId,
        );
      },
      customBottomWidget: state.isRecordingVoice 
          ? _buildVoiceRecordingOverlay(context, state) 
          : null,
      customStatusBuilder: (types.Message message, {required BuildContext context}) {
        return const SizedBox.shrink();
      },
      dateHeaderBuilder: (dynamic _) => const SizedBox.shrink(),
      bubbleBuilder: (Widget child, {required types.Message message, required bool nextMessageInGroup}) {
        final bool isMine = message.author.id == _currentUserId;
        
        final messageTime = DateTime.fromMillisecondsSinceEpoch(message.createdAt ?? DateTime.now().millisecondsSinceEpoch);
        final timeString = DateFormat('h:mm a').format(messageTime.toLocal());

        if (message is types.CustomMessage && message.metadata?['type'] == 'sending_media') {
          return child;
        }

        if (message is types.ImageMessage) {
          return ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                child,
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          timeString,
                          style: const TextStyle(fontSize: 9, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        
        final Color bubbleColor = isMine
            ? (state.isLeadership ? const Color(0xFFC5A059) : AppColor.primary)
            : AppColor.chatReceivedBubble;
            
        final Color timeColor = isMine ? Colors.white70 : AppColor.textSecondary;
        
        return Container(
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
          ),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isMine && message.author.firstName != null)
                  GestureDetector(
                    onTap: () {
                      final userId = message.author.id;
                      if (userId.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MemberProfileScreen(memberId: userId),
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12, right: 12, top: 6, bottom: 0),
                      child: Text(
                        message.author.firstName!.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColor.primary,
                        ),
                      ),
                    ),
                  ),
                child,
                Padding(
                  padding: const EdgeInsets.only(right: 12, bottom: 4, left: 12),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      timeString,
                      style: TextStyle(
                        fontSize: 9,
                        color: timeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      theme: DefaultChatTheme(
        backgroundColor: AppColor.chatBackground,
        primaryColor: state.isLeadership ? const Color(0xFFC5A059) : AppColor.primary,
        secondaryColor: AppColor.chatReceivedBubble,
        sentMessageBodyTextStyle: AppTypography.body.withColor(Colors.white),
        receivedMessageBodyTextStyle: AppTypography.body.withColor(AppColor.textPrimary),
        messageInsetsVertical: 6.0,
        messageInsetsHorizontal: 12.0,
        inputBackgroundColor: Colors.white,
        inputTextColor: AppColor.textPrimary,
        inputTextStyle: AppTypography.body,
        inputTextCursorColor: state.isLeadership ? const Color(0xFFC5A059) : AppColor.primary,
        messageBorderRadius: 16.0,
      ),
    );
  }

  String _formatRecordingDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Widget _buildVoiceRecordingOverlay(BuildContext context, CircleChatState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          const Icon(Icons.fiber_manual_record, color: Colors.red, size: 16),
          const SizedBox(width: 8),
          Text(
            'Recording: ${_formatRecordingDuration(state.recordingDurationSeconds)}',
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              context.read<CircleChatBloc>().add(const CircleVoiceRecordingCancelled());
            },
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () {
              context.read<CircleChatBloc>().add(const CircleVoiceRecordingStopped());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.send, size: 16),
            label: const Text('Send'),
          ),
        ],
      ),
    );
  }
}
