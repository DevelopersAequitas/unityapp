import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../bloc/direct_chat/direct_chat_bloc.dart';
import '../bloc/direct_chat/direct_chat_event.dart';
import '../bloc/direct_chat/direct_chat_state.dart';
import '../widgets/chat_action_bottom_sheet.dart';
import '../widgets/chat_bubble_item.dart';
import '../widgets/chat_date_header.dart';
import '../widgets/chat_empty_view.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/chat_shimmer_loading.dart';
import '../widgets/peer_profile_preview_sheet.dart';

class DirectChatScreen extends StatefulWidget {
  final String? chatId;
  final String? peerUserId;
  final String? peerName;
  final String? peerAvatar;
  final String? initialMessage;

  /// A file to send as soon as the chat is open.
  final String? attachmentPath;
  final String? attachmentType;

  const DirectChatScreen({
    super.key,
    this.chatId,
    this.peerUserId,
    this.peerName,
    this.peerAvatar,
    this.initialMessage,
    this.attachmentPath,
    this.attachmentType,
  });

  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  late final DirectChatBloc _directChatBloc;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _typingDebounce;
  bool _isCurrentlyTyping = false;
  String? _pendingAttachmentPath;
  String? _pendingAttachmentType;
  bool _pendingUploadStarted = false;

  @override
  void initState() {
    super.initState();
    PushNotificationService.instance.setActiveDirectChat(
      chatId: widget.chatId,
      peerUserId: widget.peerUserId,
    );
    if (widget.initialMessage != null && widget.initialMessage!.trim().isNotEmpty) {
      _inputController.text = widget.initialMessage!.trim();
    }
    _directChatBloc = context.read<DirectChatBloc>();
    _directChatBloc.add(InitDirectChatEvent(
          chatId: widget.chatId,
          peerUserId: widget.peerUserId,
          peerName: widget.peerName,
          peerAvatar: widget.peerAvatar,
        ));
    _scrollController.addListener(_onScroll);
    _inputController.addListener(_onInputChanged);
    if (widget.attachmentPath != null) _sendWhenOpen();
  }

  Future<void> _sendWhenOpen() async {
    await for (final state in _directChatBloc.stream) {
      if (!mounted || state.status == DirectChatStatus.error) return;
      if (state.status == DirectChatStatus.success &&
          (state.chatId ?? '').isNotEmpty) {
        _sendAttachment(
          widget.attachmentPath!,
          widget.attachmentType ?? 'file',
        );
        return;
      }
    }
  }

  void _sendAttachment(String path, String type) {
    setState(() {
      _pendingAttachmentPath = path;
      _pendingAttachmentType = type;
      _pendingUploadStarted = false;
    });
    _directChatBloc.add(
      SendDirectMessageEvent(content: '', filePath: path, fileType: type),
    );
  }

  void _onInputChanged() {
    final text = _inputController.text.trim();
    if (text.isNotEmpty) {
      if (!_isCurrentlyTyping) {
        _isCurrentlyTyping = true;
        _directChatBloc.add(const SetTypingIndicatorEvent(isTyping: true));
      }
      _typingDebounce?.cancel();
      _typingDebounce = Timer(const Duration(milliseconds: 1500), () {
        if (_isCurrentlyTyping && mounted) {
          _isCurrentlyTyping = false;
          _directChatBloc.add(const SetTypingIndicatorEvent(isTyping: false));
        }
      });
    } else {
      if (_isCurrentlyTyping) {
        _isCurrentlyTyping = false;
        _typingDebounce?.cancel();
        _directChatBloc.add(const SetTypingIndicatorEvent(isTyping: false));
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _directChatBloc.add(const LoadDirectMessagesEvent(isInitial: false));
    }
  }

  @override
  void dispose() {
    PushNotificationService.instance.clearActiveDirectChat();
    _typingDebounce?.cancel();
    if (_isCurrentlyTyping) {
      _directChatBloc.add(const SetTypingIndicatorEvent(isTyping: false));
    }
    _inputController.removeListener(_onInputChanged);
    _inputController.dispose();
    _scrollController.dispose();
    _directChatBloc.add(const ResetDirectChatEvent());
    super.dispose();
  }

  void _handleSend() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    _typingDebounce?.cancel();
    if (_isCurrentlyTyping) {
      _isCurrentlyTyping = false;
      context
          .read<DirectChatBloc>()
          .add(const SetTypingIndicatorEvent(isTyping: false));
    }
    _inputController.clear();
    context
        .read<DirectChatBloc>()
        .add(SendDirectMessageEvent(content: text));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<DirectChatBloc, DirectChatState>(
      listener: (context, state) {
        if (_pendingAttachmentPath == null) return;
        if (state.isSending) {
          _pendingUploadStarted = true;
        } else if (_pendingUploadStarted) {
          setState(() {
            _pendingAttachmentPath = null;
            _pendingAttachmentType = null;
            _pendingUploadStarted = false;
          });
        }
      },
      builder: (context, state) {
        final otherUser = state.conversation?.otherUser;
        final titleName = state.peerName ??
            otherUser?.displayName ??
            'Direct Chat';
        final photoUrl = state.peerAvatar ?? otherUser?.profilePhotoUrl;
        final peerId = state.peerUserId ?? otherUser?.id;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: InkWell(
              onTap: (peerId != null && peerId.isNotEmpty)
                  ? () => PeerProfilePreviewSheet.show(
                        context,
                        peerId: peerId,
                        displayName: titleName,
                        photoUrl: photoUrl,
                        title: otherUser?.title,
                        designation: otherUser?.designation,
                        companyName: otherUser?.companyName,
                        leaderRole: otherUser?.leaderRole,
                        category: otherUser?.category,
                        address: otherUser?.address,
                        city: otherUser?.city,
                        lifeImpactedCount: otherUser?.lifeImpactedCount,
                        isOnline: otherUser?.isOnline ?? false,
                        isVerified: otherUser?.isVerified ?? false,
                        isPro: otherUser?.isPro ?? false,
                      )
                  : null,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    AppAvatar(
                      imageUrl: photoUrl,
                      name: titleName,
                      size: 36,
                      showOnlineBadge: true,
                      isOnline: otherUser?.isOnline ?? false,
                      isPro: otherUser?.isPro ?? false,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  titleName,
                                  style: AppTypography.titleMedium.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? AppColor.darkTextPrimary
                                        : AppColor.lightTextPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (otherUser?.isVerified == true) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 14,
                                  color: AppColor.primaryBlue,
                                ),
                              ],
                              if (otherUser?.isPro == true) ...[
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppColor.brandGradient,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'PRO',
                                    style: TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            state.isPeerTyping
                                ? 'Typing...'
                                : (otherUser?.isOnline == true
                                    ? (otherUser?.category?.isNotEmpty == true
                                        ? '${otherUser!.category} • Active now'
                                        : 'Active now')
                                    : (otherUser?.category?.isNotEmpty == true
                                        ? otherUser!.category!
                                        : 'Offline')),
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11,
                              color: state.isPeerTyping
                                  ? AppColor.primaryBlue
                                  : (otherUser?.isOnline == true
                                      ? const Color(0xFF10B981)
                                      : (isDark
                                          ? AppColor.darkTextSecondary
                                          : AppColor.lightTextSecondary)),
                              fontWeight: (state.isPeerTyping || otherUser?.isOnline == true)
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: state.status == DirectChatStatus.loading &&
                        state.messages.isEmpty
                    ? const ChatShimmerLoading()
                    : state.messages.isEmpty
                        ? ChatEmptyView(
                            icon: Icons.waving_hand_rounded,
                            title: 'Say Hello to $titleName',
                            subtitle:
                                'Send a message or voice note to introduce yourself and start collaborating.',
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            reverse: true,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: state.messages.length,
                            itemBuilder: (context, index) {
                              final msg = state.messages[index];
                              final showDate = index == state.messages.length - 1 ||
                                  !_isSameDay(msg.createdAt,
                                      state.messages[index + 1].createdAt);

                              return Column(
                                children: [
                                  if (showDate) ChatDateHeader(date: msg.createdAt),
                                  ChatBubbleItem(
                                    isDirect: true,
                                    message: msg,
                                    onLongPress: () => _showMessageActions(msg),
                                    onReactionTap: (emoji) {
                                      context.read<DirectChatBloc>().add(
                                            ToggleMessageReactionEvent(
                                              messageId: msg.id,
                                              emoji: emoji,
                                            ),
                                          );
                                    },
                                  ),
                                ],
                              );
                            },
                          ),
              ),
              if (_pendingAttachmentPath != null) _buildPendingAttachment(),
              ChatInputBar(
                controller: _inputController,
                onSend: _handleSend,
                onSendAttachment: _sendAttachment,
                // Media sends show progress on the pending attachment itself.
                isSending: state.isSending && _pendingAttachmentPath == null,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPendingAttachment() {
    final path = _pendingAttachmentPath!;
    final type = (_pendingAttachmentType ?? '').toLowerCase();
    final isImage = type == 'image';
    final isVideo = type == 'video';

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: 220,
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: isImage ? 160 : (isVideo ? 124 : 64),
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isImage)
                      Image.file(
                        File(path),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: Colors.black87,
                          child: Icon(
                            Icons.image_outlined,
                            color: Colors.white70,
                            size: 36,
                          ),
                        ),
                      )
                    else
                      ColoredBox(
                        color: isVideo
                            ? Colors.black87
                            : AppColor.lightSurfaceMuted,
                        child: Center(
                          child: Icon(
                            isVideo
                                ? Icons.videocam_rounded
                                : Icons.graphic_eq_rounded,
                            color: isVideo
                                ? Colors.white70
                                : AppColor.primaryBlue,
                            size: isVideo ? 42 : 30,
                          ),
                        ),
                      ),
                    ColoredBox(color: Colors.black.withValues(alpha: 0.42)),
                    const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 3, right: 4),
              child: Text(
                'Sending…',
                style: TextStyle(fontSize: 11, color: AppColor.lightTextSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _showMessageActions(ChatMessageEntity msg) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChatActionBottomSheet(
        message: msg,
        onReact: (emoji) {
          context.read<DirectChatBloc>().add(
                ToggleMessageReactionEvent(
                  messageId: msg.id,
                  emoji: emoji,
                ),
              );
        },
        onReply: () {
          _inputController.text = '@${msg.sender?.displayName ?? 'Peer'} ';
        },
        onDeleteForMe: () {
          context.read<DirectChatBloc>().add(DeleteDirectMessageItemEvent(
                messageId: msg.id,
                forEveryone: false,
              ));
        },
        onDeleteForEveryone: msg.isMine
            ? () {
                context.read<DirectChatBloc>().add(DeleteDirectMessageItemEvent(
                      messageId: msg.id,
                      forEveryone: true,
                    ));
              }
            : null,
      ),
    );
  }
}
