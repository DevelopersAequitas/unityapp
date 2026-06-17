import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart' hide ChatState;
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:unity/bloc/chat/bloc/chat_bloc.dart';
import 'package:unity/bloc/chat/bloc/chat_event.dart';
import 'package:unity/bloc/chat/bloc/chat_state.dart';
import 'package:unity/models/chat_models.dart' as model;
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_bloc.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class ChatScreen extends StatelessWidget {
  final model.Chat chat;
  const ChatScreen({super.key, required this.chat});

  static String? activeChatId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChatBloc>(
      create: (context) => ChatBloc(
        chatService: ChatService(),
        cacheService: ChatCacheService(),
        realtimeService: RealtimeService(),
        voiceRecordingService: VoiceRecordingService(),
        peerService: PeerService(),
        chat: chat,
      )..add(ChatStarted(chat.id)),
      child: _ChatRoomView(chat: chat),
    );
  }
}

class _ChatRoomView extends StatefulWidget {
  final model.Chat chat;
  const _ChatRoomView({required this.chat});

  @override
  State<_ChatRoomView> createState() => _ChatRoomViewState();
}

class _ChatRoomViewState extends State<_ChatRoomView> {
  final SafeTextEditingController _textController = SafeTextEditingController();

  @override
  void initState() {
    super.initState();
    ChatScreen.activeChatId = widget.chat.id;
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    if (ChatScreen.activeChatId == widget.chat.id) {
      ChatScreen.activeChatId = null;
    }
    _textController.removeListener(_onTextChanged);
    super.dispose();
    _textController.forceDispose();
  }

  void _onTextChanged() {
    if (!mounted) return;
    try {
      context.read<ChatBloc>().add(
        TypingStatusChanged(_textController.text.trim().isNotEmpty),
      );
    } catch (_) {
      // Prevent exception if text controller is accessed during or after disposal
    }
  }



  types.Message _mapToFlyerMessage(
    model.ChatMessage msg,
    String currentUserId,
  ) {
    final author = types.User(
      id: msg.senderId,
      firstName: msg.senderId == currentUserId
          ? 'You'
          : (msg.sender?.displayName ?? 'User'),
      imageUrl: msg.senderId == currentUserId
          ? null
          : msg.sender?.profilePhotoUrl,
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
          status: msg.isRead ? types.Status.seen : types.Status.sent,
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
          status: msg.isRead ? types.Status.seen : types.Status.sent,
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
          status: msg.isRead ? types.Status.seen : types.Status.sent,
        );
      }
    }

    return types.TextMessage(
      id: msg.id,
      author: author,
      createdAt: timestamp,
      text: msg.content,
      status: msg.isRead ? types.Status.seen : types.Status.sent,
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
      context.read<ChatBloc>().add(FilesPicked([File(result.path)]));
      context.read<ChatBloc>().add(const MessageSent(''));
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
      context.read<ChatBloc>().add(FilesPicked([File(result.path)]));
      context.read<ChatBloc>().add(const MessageSent(''));
    }
  }

  void _showAttachmentMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (bCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_rounded,
                color: AppColor.primary,
              ),
              title: const Text('Photo Gallery'),
              onTap: () {
                Navigator.pop(bCtx);
                _handleImageSelection();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_rounded,
                color: AppColor.primary,
              ),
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
                context.read<ChatBloc>().add(const VoiceRecordingStarted());
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onMessageLongPress(BuildContext context, types.Message message) {
    final chatState = context.read<ChatBloc>().state;
    final otherId = widget.chat.otherUser?.id;
    final currentUserId = otherId == widget.chat.user1Id
        ? widget.chat.user2Id
        : widget.chat.user1Id;
    final isMine = message.author.id == currentUserId;

    showModalBottomSheet(
      context: context,
      builder: (bCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.red,
              ),
              title: const Text('Delete for Me'),
              onTap: () {
                Navigator.pop(bCtx);
                final originalMsg = chatState.messages.firstWhere(
                  (m) => m.id == message.id,
                );
                context.read<ChatBloc>().add(
                  BulkDeleteMessages([originalMsg], false),
                );
              },
            ),
            if (isMine)
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_rounded,
                  color: Colors.red,
                ),
                title: const Text('Delete for Everyone'),
                onTap: () {
                  Navigator.pop(bCtx);
                  final originalMsg = chatState.messages.firstWhere(
                    (m) => m.id == message.id,
                  );
                  context.read<ChatBloc>().add(
                    BulkDeleteMessages([originalMsg], true),
                  );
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
    final otherId = widget.chat.otherUser?.id;
    final currentUserId = otherId == widget.chat.user1Id
        ? widget.chat.user2Id
        : widget.chat.user1Id;

    return BlocBuilder<ChatBloc, ChatState>(
      builder: (context, state) {
        final userStatusState = context.watch<UserStatusBloc>().state;
        final isOnline = otherId != null
            ? (userStatusState.onlineUsers[otherId] ?? false)
            : false;

        String subtitle = isOnline ? 'Online' : 'Offline';
        if (state.otherIsTyping) {
          subtitle = 'typing...';
        }

        return Scaffold(
          appBar: SharedAppBar(
            title: InkWell(
              onTap: () {
                final otherId = widget.chat.otherUser?.id;
                if (otherId != null && otherId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          MemberProfileScreen(memberId: otherId),
                    ),
                  );
                }
              },
              child: Row(
                children: [
                  UserStatusAvatar(
                    userId: otherId ?? '',
                    avatarUrl: widget.chat.otherUser?.profilePhotoUrl ?? '',
                    userName: widget.chat.otherUser?.displayName,
                    size: 36,
                    showRank: false,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.chat.otherUser?.displayName ?? 'Chat',
                          style: AppTypography.appBarTitle
                              .withColor(AppColor.textPrimary)
                              .copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          subtitle,
                          style: AppTypography.caption.copyWith(
                            color: subtitle == 'typing...'
                                ? AppColor.primary
                                : (subtitle == 'Online'
                                      ? AppColor.success
                                      : AppColor.textSecondary),
                            fontWeight:
                                subtitle == 'typing...' || subtitle == 'Online'
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: _buildChatBody(context, state, currentUserId),
        );
      },
    );
  }

  Widget _buildChatBody(
    BuildContext context,
    ChatState state,
    String currentUserId,
  ) {
    if (state.status == ChatStatus.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColor.primary),
      );
    }

    if (state.status == ChatStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(state.error ?? 'An error occurred loading messages.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    context.read<ChatBloc>().add(ChatStarted(widget.chat.id)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final flyerMessages = state.messages
        .map((m) => _mapToFlyerMessage(m, currentUserId))
        .toList();

    final chatWidget = Chat(
      messages: flyerMessages,
      onSendPressed: (types.PartialText partialText) {
        context.read<ChatBloc>().add(MessageSent(partialText.text));
      },
      onAttachmentPressed: () => _showAttachmentMenu(context),
      onMessageLongPress: (context, msg) => _onMessageLongPress(context, msg),
      user: types.User(id: currentUserId),
      inputOptions: InputOptions(textEditingController: _textController),
      customMessageBuilder: (types.Message message, {required int messageWidth}) {
        if (message is types.CustomMessage && message.metadata?['type'] == 'sending_media') {
          final isMine = message.author.id == currentUserId;
          return _buildSendingMediaBubble(isMine);
        }
        return const SizedBox.shrink();
      },
      audioMessageBuilder:
          (types.AudioMessage message, {required int messageWidth}) {
            return AudioBubblePlayer(
              audioUrl: message.uri,
              isSender: message.author.id == currentUserId,
            );
          },
      customBottomWidget: state.isRecordingVoice
          ? _buildVoiceRecordingOverlay(context, state)
          : null,
      customStatusBuilder:
          (types.Message message, {required BuildContext context}) {
            return const SizedBox.shrink();
          },
      dateHeaderBuilder: (dynamic _) => const SizedBox.shrink(),
      bubbleBuilder:
          (
            Widget child, {
            required types.Message message,
            required bool nextMessageInGroup,
          }) {
            final bool isMine = message.author.id == currentUserId;

            final messageTime = DateTime.fromMillisecondsSinceEpoch(
              message.createdAt ?? DateTime.now().millisecondsSinceEpoch,
            );
            final timeString = DateFormat(
              'h:mm a',
            ).format(messageTime.toLocal());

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
                            if (isMine) ...[
                              const SizedBox(width: 4),
                              Icon(
                                message.status == types.Status.seen
                                    ? Icons.done_all
                                    : Icons.done,
                                size: 12,
                                color: message.status == types.Status.seen
                                    ? Colors.blue
                                    : Colors.white70,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            final Color bubbleColor = isMine
                ? AppColor.primary
                : AppColor.chatReceivedBubble;

            final Color timeColor = isMine
                ? Colors.white70
                : AppColor.textSecondary;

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  child,
                  Padding(
                    padding: const EdgeInsets.only(
                      right: 12,
                      bottom: 6,
                      left: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          timeString,
                          style: TextStyle(fontSize: 9, color: timeColor),
                        ),
                        if (isMine) ...[
                          const SizedBox(width: 4),
                          Icon(
                            message.status == types.Status.seen
                                ? Icons.done_all
                                : Icons.done,
                            size: 12,
                            color: message.status == types.Status.seen
                                ? Colors.blue
                                : timeColor,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
      theme: DefaultChatTheme(
        backgroundColor: AppColor.chatBackground,
        primaryColor: AppColor.primary,
        secondaryColor: AppColor.chatReceivedBubble,
        sentMessageBodyTextStyle: AppTypography.body.withColor(Colors.white),
        receivedMessageBodyTextStyle: AppTypography.body.withColor(
          AppColor.textPrimary,
        ),
        inputBackgroundColor: Colors.white,
        inputTextColor: AppColor.textPrimary,
        inputTextStyle: AppTypography.body,
        inputTextCursorColor: AppColor.primary,
        messageBorderRadius: 16.0,
      ),
    );

    return chatWidget;
  }

  String _formatRecordingDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Widget _buildVoiceRecordingOverlay(BuildContext context, ChatState state) {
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
              context.read<ChatBloc>().add(const VoiceRecordingCancelled());
            },
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () {
              context.read<ChatBloc>().add(const VoiceRecordingStopped());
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

class SafeTextEditingController extends TextEditingController {
  SafeTextEditingController({super.text});

  bool _isRealDisposed = false;

  @override
  // ignore: must_call_super
  void dispose() {
    // No-op to prevent premature disposal by third-party widgets
  }

  void forceDispose() {
    if (!_isRealDisposed) {
      _isRealDisposed = true;
      super.dispose();
    }
  }
}

class AudioBubblePlayer extends StatefulWidget {
  final String audioUrl;
  final bool isSender;

  const AudioBubblePlayer({
    super.key,
    required this.audioUrl,
    required this.isSender,
  });

  @override
  State<AudioBubblePlayer> createState() => _AudioBubblePlayerState();
}

class _AudioBubblePlayerState extends State<AudioBubblePlayer> {
  late final AudioPlayer _audioPlayer;
  bool _isPlaying = false;
  double _playbackRate = 1.0;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  StreamSubscription? _durationSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _playerStateSub;
  StreamSubscription? _playerCompleteSub;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();

    _durationSub = _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });

    _positionSub = _audioPlayer.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });

    _playerStateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });
      }
    });

    _playerCompleteSub = _audioPlayer.onPlayerComplete.listen((event) {
      if (mounted) {
        setState(() {
          _position = Duration.zero;
          _isPlaying = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _durationSub?.cancel();
    _positionSub?.cancel();
    _playerStateSub?.cancel();
    _playerCompleteSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        await _audioPlayer.play(UrlSource(widget.audioUrl));
        await _audioPlayer.setPlaybackRate(_playbackRate);
      }
    } catch (e) {
      debugPrint('Error playing audio: $e');
    }
  }

  Future<void> _changeSpeed() async {
    setState(() {
      if (_playbackRate == 1.0) {
        _playbackRate = 1.5;
      } else if (_playbackRate == 1.5) {
        _playbackRate = 2.0;
      } else {
        _playbackRate = 1.0;
      }
    });
    if (_isPlaying) {
      try {
        await _audioPlayer.setPlaybackRate(_playbackRate);
      } catch (e) {
        debugPrint('Error setting playback rate: $e');
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = widget.isSender ? Colors.white : AppColor.primary;
    final textColor = widget.isSender ? Colors.white70 : AppColor.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      width: 240,
      child: Row(
        children: [
          // Play/Pause button
          GestureDetector(
            onTap: _togglePlay,
            child: CircleAvatar(
              radius: 18,
              backgroundColor: widget.isSender
                  ? Colors.white.withValues(alpha: 0.2)
                  : AppColor.primary.withValues(alpha: 0.1),
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow_rounded,
                color: iconColor,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Progress Seek Bar and duration
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Slider/SeekBar
                SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                    activeTrackColor: widget.isSender
                        ? Colors.white
                        : AppColor.primary,
                    inactiveTrackColor: widget.isSender
                        ? Colors.white30
                        : Colors.grey[300],
                    thumbColor: widget.isSender
                        ? Colors.white
                        : AppColor.primary,
                  ),
                  child: Slider(
                    min: 0.0,
                    max: _duration.inMilliseconds.toDouble() > 0.0
                        ? _duration.inMilliseconds.toDouble()
                        : 1.0,
                    value: _position.inMilliseconds.toDouble().clamp(
                      0.0,
                      _duration.inMilliseconds.toDouble() > 0.0
                          ? _duration.inMilliseconds.toDouble()
                          : 1.0,
                    ),
                    onChanged: (value) async {
                      await _audioPlayer.seek(
                        Duration(milliseconds: value.toInt()),
                      );
                    },
                  ),
                ),
                // Timer
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(_position),
                        style: TextStyle(color: textColor, fontSize: 11),
                      ),
                      Text(
                        _formatDuration(_duration),
                        style: TextStyle(color: textColor, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          // Playback speed control
          GestureDetector(
            onTap: _changeSpeed,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: widget.isSender
                    ? Colors.white.withValues(alpha: 0.15)
                    : AppColor.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_playbackRate.toStringAsFixed(1).replaceAll('.0', '')}x',
                style: TextStyle(
                  color: widget.isSender ? Colors.white : AppColor.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Microphone icon
          Icon(
            Icons.mic_rounded,
            color: widget.isSender
                ? Colors.white70
                : AppColor.primary.withValues(alpha: 0.5),
            size: 18,
          ),
        ],
      ),
    );
  }
}
