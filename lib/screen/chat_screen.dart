import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/widgets/voice_message_player.dart';
import 'package:unity/widgets/shared_app_bar.dart';

class ChatScreen extends StatefulWidget {
  final Chat chat;

  const ChatScreen({super.key, required this.chat});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final ChatCacheService _cacheService = ChatCacheService();
  final RealtimeService _realtimeService = RealtimeService();
  final VoiceRecordingService _voiceRecordingService = VoiceRecordingService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();

  final List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;
  Timer? _pollTimer;
  bool _isEmojiPickerVisible = false;
  bool _isTyping = false;
  bool _otherIsTyping = false;

  // Unread state inside this chat
  int _unreadFromOtherCount = 0;
  String? _firstUnreadMessageId;
  bool _hasInitialScrollDone = false;

  /// Selected files to attach to message
  final List<File> _selectedFiles = [];

  /// Voice recording state
  bool _isRecordingVoice = false;
  Timer? _recordingTimer;
  int _recordingDurationSeconds = 0;
  Offset _recordingSwipeOffset = Offset.zero;

  /// Keys for each message so we can scroll to "first unread" smoothly.
  final Map<String, GlobalKey> _messageKeys = {};

  /// WhatsApp-style multi-select: when true, messages show checkboxes and tap toggles selection.
  bool _isSelectionMode = false;
  final Set<String> _selectedMessageIds = {};

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _messageController.addListener(_onMessageChanged);

    // Realtime typing via Laravel Reverb (Pusher protocol).
    // Backend:
    // - Channel (server): chat.{chatId} via PrivateChannel
    // - Channel (client): private-chat.{chatId}
    // - Event name: chat.typing
    // Wrap with catchError to handle network connection failures gracefully
    _realtimeService
        .subscribeToTyping(
          chatId: widget.chat.id,
          onTyping:
              ({
                required String chatId,
                required String userId,
                required bool isTyping,
              }) {
                // Determine local (current) user id based on chat participants.
                final otherId = widget.chat.otherUser?.id;
                final currentUserId = otherId == widget.chat.user1Id
                    ? widget.chat.user2Id
                    : widget.chat.user1Id;

                // Only show indicator when the OTHER user is typing.
                if (!mounted || userId == currentUserId) return;
                if (chatId != widget.chat.id) return;

                setState(() {
                  _otherIsTyping = isTyping;
                });
              },
        )
        .catchError((e) {
          // Realtime typing is non-critical; if connection fails, chat still works.
          // Error is logged but doesn't crash the chat screen.
          debugPrint('Realtime typing connection failed: $e');
        });

    // Periodically refresh messages so new messages appear while the
    // chat screen is open. Typing-indicator itself is realtime via WS.
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _refreshMessages();
    });
  }

  @override
  void dispose() {
    // Ensure typing is cleared on exit
    if (_isTyping) {
      _chatService.stopTyping(widget.chat.id);
    }
    _realtimeService.unsubscribeFromChat(widget.chat.id);
    _pollTimer?.cancel();
    _recordingTimer?.cancel();

    // Clean up voice recording
    if (_isRecordingVoice) {
      _voiceRecordingService.cancelRecording();
    }
    _voiceRecordingService.dispose();

    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _onMessageChanged() {
    final hasText = _messageController.text.trim().isNotEmpty;

    // Immediately notify backend when user starts typing.
    if (hasText && !_isTyping) {
      _isTyping = true;
      _chatService.startTyping(widget.chat.id);
    }

    // When user stops typing (clears text), send stop immediately.
    if (!hasText && _isTyping) {
      _isTyping = false;
      _chatService.stopTyping(widget.chat.id);
    }

    setState(() {});
  }

  Future<void> _loadMessages() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      List<ChatMessage> msgs;
      final startTime = DateTime.now();

      // Try to use cached messages first (loaded in ChatListScreen)
      final cachedMessages = _cacheService.getCachedMessages(widget.chat.id);

      if (cachedMessages.isNotEmpty) {
        // Use cached messages - instant load like WhatsApp
        msgs = cachedMessages;
        final loadTime = DateTime.now().difference(startTime);
        debugPrint(
          '⚡ CACHE HIT: Loaded ${msgs.length} messages from cache for chat ${widget.chat.id} in ${loadTime.inMilliseconds}ms',
        );
      } else {
        // Fall back to API if cache is empty (first time or not cached)
        final apiStartTime = DateTime.now();
        msgs = await _chatService.getMessages(widget.chat.id, perPage: 500);
        final apiLoadTime = DateTime.now().difference(apiStartTime);

        // Cache the newly loaded messages for future use
        _cacheService.addMessagesToCache(widget.chat.id, msgs);
        debugPrint(
          '🌐 API CALL: Loaded ${msgs.length} messages from API for chat ${widget.chat.id} in ${apiLoadTime.inMilliseconds}ms and cached for future use',
        );
      }

      // Ensure messages are in chronological order (oldest -> newest),
      // so they appear step by step like WhatsApp.
      msgs.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(msgs);
        _isLoading = false;
      });
      // Refresh unread metadata (count + "first unread" marker) based on
      // the freshly loaded messages and scroll to the most relevant spot:
      // - If there are unread messages, jump to the first unread.
      // - Otherwise, jump to the latest message.
      _updateUnreadMetadata();
      _scrollToInitialPosition();

      // Mark as read once loaded
      await _chatService.markChatRead(widget.chat.id);

      // Immediately refresh from server so any read-status changes
      // (e.g. ticks) are reflected while the user is still on this screen,
      // instead of only after reopening the chat later.
      await _refreshMessages();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Lightweight refresh used by the polling timer.
  /// Keeps the list in sync without showing loading spinners.
  Future<void> _refreshMessages() async {
    if (!mounted || _isLoading) return;

    try {
      final msgs = await _chatService.getMessages(widget.chat.id, perPage: 500);
      // Keep order consistent with initial load.
      msgs.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (!mounted) return;

      if (msgs.isEmpty && _messages.isEmpty) return;

      // If the last message is the same AND its read-status hasn't changed,
      // we assume there is no relevant update. Otherwise, refresh list so
      // tick colors (read/delivered) update immediately.
      if (msgs.length == _messages.length &&
          msgs.isNotEmpty &&
          _messages.isNotEmpty) {
        final lastNew = msgs.last;
        final lastOld = _messages.last;
        if (lastNew.id == lastOld.id && lastNew.isRead == lastOld.isRead) {
          return;
        }
      }

      setState(() {
        _messages
          ..clear()
          ..addAll(msgs);
      });

      // Keep unread metadata in sync with latest payload and ensure the
      // scroll position makes sense:
      // - First time: behave like initial load (jump to first unread / bottom).
      // - Later refreshes: keep pinned to latest message.
      _updateUnreadMetadata();
      if (_hasInitialScrollDone) {
        _scrollToBottom();
      } else {
        _scrollToInitialPosition();
      }
    } catch (_) {
      // Silently ignore polling errors so they don't disturb the user
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      // Jump instantly so user does not see scrolling animation.
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  /// Update unread count and first unread marker based on current messages.
  void _updateUnreadMetadata() {
    final otherId = widget.chat.otherUser?.id;
    if (otherId == null || otherId.isEmpty) {
      _unreadFromOtherCount = 0;
      _firstUnreadMessageId = null;
      return;
    }

    // Primary: trust per-message isRead flags from backend.
    var unreadFromOther = _messages
        .where((m) => !m.isRead && m.senderId == otherId)
        .toList();

    // Fallback: if backend does not yet flag individual messages but
    // Chat.unreadCount is set, assume the last N messages from the other
    // user are unread. This lets us still show the correct area when the
    // user first opens the chat.
    if (unreadFromOther.isEmpty && widget.chat.unreadCount > 0) {
      final otherMessages = _messages
          .where((m) => m.senderId == otherId)
          .toList();
      final n = widget.chat.unreadCount.clamp(0, otherMessages.length);
      if (n > 0) {
        unreadFromOther = otherMessages.sublist(otherMessages.length - n);
      }
    }

    _unreadFromOtherCount = unreadFromOther.length;
    _firstUnreadMessageId = unreadFromOther.isNotEmpty
        ? unreadFromOther.first.id
        : null;
  }

  /// On first open, scroll so that the first unread message is visible.
  /// If there are no unread messages, scroll to the bottom (latest).
  void _scrollToInitialPosition() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      if (_firstUnreadMessageId != null) {
        final key = _messageKeys[_firstUnreadMessageId!];
        if (key?.currentContext != null) {
          _hasInitialScrollDone = true;
          // Ensure the first unread is visible IMMEDIATELY (no scroll animation).
          Scrollable.ensureVisible(
            key!.currentContext!,
            alignment: 0.1,
            duration: Duration.zero,
            curve: Curves.linear,
          );
          return;
        }
      }

      _hasInitialScrollDone = true;
      _scrollToBottom();
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    final hasText = text.isNotEmpty;
    final hasFiles = _selectedFiles.isNotEmpty;

    // Must have text or files to send
    if (!hasText && !hasFiles) return;
    if (_isSending) return;

    // Determine current user id based on chat participants
    final otherId = widget.chat.otherUser?.id;
    final currentUserId = otherId == widget.chat.user1Id
        ? widget.chat.user2Id
        : widget.chat.user1Id;

    // Create an optimistic (local) message so the UI updates instantly.
    // Behaves like WhatsApp "single tick" while sending.
    final tempMessage = ChatMessage(
      id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
      chatId: widget.chat.id,
      senderId: currentUserId,
      content: hasText ? text : (hasFiles ? '[Sending media...]' : ''),
      // Not yet read by the other user
      isRead: false,
      createdAt: DateTime.now(),
      sender: widget.chat.otherUser == null
          ? null
          : ChatUser(
              id: currentUserId,
              displayName: 'You',
              profilePhotoUrl: null,
            ),
    );

    // Store files locally before clearing
    final filesToSend = List<File>.from(_selectedFiles);

    setState(() {
      _isSending = true;
      _messages.add(tempMessage);
      _messageController.clear();
      _selectedFiles.clear();
    });

    try {
      final ChatMessage sent;
      if (hasFiles) {
        // Send with attachments
        sent = await _chatService.sendMessageWithAttachments(
          widget.chat.id,
          content: hasText ? text : null,
          files: filesToSend,
        );
      } else {
        // Send text only
        sent = await _chatService.sendMessage(widget.chat.id, text);
      }

      if (!mounted) return;
      setState(() {
        final index = _messages.indexWhere((m) => m.id == tempMessage.id);
        if (index != -1) {
          _messages[index] = sent;
        } else {
          _messages.add(sent);
        }
        _isSending = false;
      });

      // Update cache with new message
      _cacheService.addMessageToCache(widget.chat.id, sent);

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((m) => m.id == tempMessage.id);
        _isSending = false;
        // Put text and files back so user can try again easily
        _messageController.text = text;
        _selectedFiles.addAll(filesToSend);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to send message. Please try again.',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Pick image from gallery
  Future<void> _pickImageFromGallery() async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (images.isNotEmpty) {
        // Use ImageEditorScreen for each selected image with chatMedia type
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
            setState(() {
              _selectedFiles.add(result['file'] as File);
            });
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to pick image. Please try again.',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Pick video from gallery
  Future<void> _pickVideoFromGallery() async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );

      if (video != null) {
        setState(() {
          _selectedFiles.add(File(video.path));
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to pick video. Please try again.',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Take photo with camera
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (photo != null) {
        setState(() {
          _selectedFiles.add(File(photo.path));
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to take photo. Please try again.',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Record video with camera
  Future<void> _recordVideo() async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 5),
      );

      if (video != null) {
        setState(() {
          _selectedFiles.add(File(video.path));
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to record video. Please try again.',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Show attachment options bottom sheet
  void _showAttachmentOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text('Share Content', style: AppTypography.title.semiBold),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildAttachmentOption(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    color: Colors.purple,
                    onTap: () {
                      Navigator.pop(context);
                      _pickImageFromGallery();
                    },
                  ),
                  _buildAttachmentOption(
                    icon: Icons.videocam_rounded,
                    label: 'Video',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.pop(context);
                      _pickVideoFromGallery();
                    },
                  ),
                  _buildAttachmentOption(
                    icon: Icons.camera_alt_rounded,
                    label: 'Camera',
                    color: Colors.pink,
                    onTap: () {
                      Navigator.pop(context);
                      _takePhoto();
                    },
                  ),
                  _buildAttachmentOption(
                    icon: Icons.video_camera_back_rounded,
                    label: 'Record',
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context);
                      _recordVideo();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTypography.caption.withColor(Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  /// Remove a selected file
  void _removeSelectedFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  /// Start or stop voice recording
  /// First tap: starts recording
  /// Second tap: stops recording and attaches the voice file
  Future<void> _toggleVoiceRecording() async {
    try {
      if (!_isRecordingVoice) {
        // START RECORDING
        FocusScope.of(context).unfocus(); // Hide keyboard
        setState(() {
          _isRecordingVoice = true;
          _recordingDurationSeconds = 0;
        });

        // Start the recording timer to update duration every second
        _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() {
            _recordingDurationSeconds++;
          });
        });

        // Start recording via service
        await _voiceRecordingService.startRecording();
      } else {
        // STOP RECORDING
        _recordingTimer?.cancel();

        // Stop recording and get the file
        final voiceFile = await _voiceRecordingService.stopRecording();

        setState(() {
          _isRecordingVoice = false;
          _recordingDurationSeconds = 0;
        });

        if (voiceFile != null && await voiceFile.exists()) {
          // Add the voice file to selected files (like media attachment)
          setState(() {
            _selectedFiles.add(voiceFile);
          });

          // Optionally show a snackbar
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Voice note recorded and attached',
                style: AppTypography.bodySmall.copyWith(color: Colors.white),
              ),
              backgroundColor: const Color(0xFF00A884),
              duration: const Duration(seconds: 1),
            ),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to record voice note',
                style: AppTypography.bodySmall.copyWith(color: Colors.white),
              ),
              backgroundColor: AppColor.error,
            ),
          );
        }
      }
    } catch (e) {
      print('Error in voice recording: $e');
      setState(() {
        _isRecordingVoice = false;
        _recordingDurationSeconds = 0;
      });
      _recordingTimer?.cancel();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Voice recording error: $e',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Cancel voice recording
  Future<void> _cancelVoiceRecording() async {
    try {
      _recordingTimer?.cancel();
      await _voiceRecordingService.cancelRecording();
      setState(() {
        _isRecordingVoice = false;
        _recordingDurationSeconds = 0;
        _recordingSwipeOffset = Offset.zero;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Voice note discarded',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: Colors.grey.shade700,
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      print('Error canceling recording: $e');
    }
  }

  static const _bgChat = Color(0xFFFFFFFF);
  static const _bubbleReceived = Color(0xFFF1F5F9);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF94A3B8);
  static const _accentBlue = Color(0xFF3B82F6);
  static const _sendButtonGreen = Color(0xFF00A884);

  @override
  Widget build(BuildContext context) {
    final other = widget.chat.otherUser;
    final title = other?.displayName ?? 'Chat';

    return Scaffold(
      backgroundColor: _bgChat,
      appBar: _isSelectionMode
          ? _buildSelectionAppBar()
          : _buildNormalAppBar(other, title),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          // Show typing indicator when the OTHER user is typing (hidden in selection mode).
          if (!_isSelectionMode && _otherIsTyping)
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  height: 30,
                  width: 60,
                  child: Lottie.asset('assets/typing.json', repeat: true),
                ),
              ),
            ),
          if (!_isSelectionMode) ...[
            _buildInputBar(),
            if (_isEmojiPickerVisible) _buildEmojiPicker(),
          ],
          SizedBox(height: MediaQuery.of(context).padding.bottom + 4),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildNormalAppBar(ChatUser? other, String title) {
    return SharedAppBar(
      backgroundColor: AppColor.primary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: AppAvatarSizes.medium,
            backgroundColor: Colors.white.withOpacity(0.3),
            backgroundImage:
                (other?.profilePhotoUrl != null &&
                    (other?.profilePhotoUrl ?? '').isNotEmpty)
                ? NetworkImage(other!.profilePhotoUrl!)
                : null,
            child:
                (other?.profilePhotoUrl == null ||
                    (other?.profilePhotoUrl ?? '').isEmpty)
                ? Text(
                    title.isNotEmpty ? title[0].toUpperCase() : '?',
                    style: AppTypography.titleSmall.withColor(Colors.white),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTypography.appBarTitle.withColor(Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
                if (_messages.isNotEmpty)
                  Text(
                    _unreadFromOtherCount > 0
                        ? '$_unreadFromOtherCount unread · ${_messages.length} messages'
                        : '${_messages.length} messages',
                    style: AppTypography.captionSmall.withColor(Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildSelectionAppBar() {
    final count = _selectedMessageIds.length;
    final selectedMessages = _messages
        .where((m) => _selectedMessageIds.contains(m.id))
        .toList();
    final otherId = widget.chat.otherUser?.id;
    final currentUserId = otherId == widget.chat.user1Id
        ? widget.chat.user2Id
        : widget.chat.user1Id;
    final anyMine = selectedMessages.any((m) => m.senderId == currentUserId);

    return SharedAppBar(
      backgroundColor: AppColor.primary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.close, color: Colors.white),
        onPressed: _exitSelectionMode,
      ),
      title: Text(
        count == 1 ? '1 selected' : '$count selected',
        style: AppTypography.title.withColor(Colors.white),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.delete_outlined, color: Colors.white),
          onPressed: count == 0
              ? null
              : () => _showBulkDeleteOptions(selectedMessages, anyMine),
        ),
      ],
    );
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedMessageIds.clear();
    });
  }

  Widget _buildMessages() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF0F172A),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading messages',
              style: AppTypography.body.withColor(const Color(0xFF94A3B8)),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 44,
              color: AppColor.error.withOpacity(0.7),
            ),
            const SizedBox(height: 16),
            Text(
              'Couldn’t load messages',
              style: AppTypography.body.withColor(const Color(0xFF64748B)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 56,
              color: const Color(0xFF94A3B8),
            ),
            const SizedBox(height: 20),
            Text(
              'Say hi and start the conversation',
              style: AppTypography.titleSmall.medium.withColor(
                const Color(0xFF64748B),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        final isMine =
            msg.senderId == widget.chat.user1Id ||
                msg.senderId == widget.chat.user2Id
            ? msg.senderId != widget.chat.otherUser?.id
            : false;

        final canSelect = !msg.id.startsWith('temp-');
        final isSelected = _selectedMessageIds.contains(msg.id);
        final isFirstUnread =
            _firstUnreadMessageId != null && msg.id == _firstUnreadMessageId;

        final key = _messageKeys[msg.id] ??= GlobalKey();

        return KeyedSubtree(
          key: key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isFirstUnread && _unreadFromOtherCount > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 0,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'New messages',
                        style: AppTypography.captionSmall.withColor(_textMuted),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: isMine
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_isSelectionMode && canSelect)
                      GestureDetector(
                        onTap: () => _toggleMessageSelection(msg.id),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            isSelected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: isSelected ? _accentBlue : _textMuted,
                            size: 24,
                          ),
                        ),
                      ),
                    if (!_isSelectionMode && !isMine) const SizedBox(width: 4),
                    Flexible(
                      child: Align(
                        alignment: isMine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () {
                            if (!canSelect) return;
                            if (_isSelectionMode) {
                              _toggleMessageSelection(msg.id);
                            } else {
                              setState(() {
                                _isSelectionMode = true;
                                _selectedMessageIds.add(msg.id);
                              });
                            }
                          },
                          onTap: () {
                            if (_isSelectionMode && canSelect) {
                              _toggleMessageSelection(msg.id);
                            }
                          },
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              // Make bubbles responsive to available width:
                              // use up to 80% of row width so they look good
                              // on both small phones and large devices.
                              final maxBubbleWidth = constraints.maxWidth * 0.8;
                              final hasAttachments = msg.hasAttachments;
                              final hasContent =
                                  msg.content.isNotEmpty &&
                                  !msg.content.startsWith('[Sending');

                              return Container(
                                constraints: BoxConstraints(
                                  maxWidth: maxBubbleWidth,
                                ),
                                decoration: BoxDecoration(
                                  // For your outgoing messages, mimic WhatsApp light green bubble.
                                  color: isMine
                                      ? const Color(0xFFE7FFDB)
                                      : _bubbleReceived,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(18),
                                    topRight: const Radius.circular(18),
                                    bottomLeft: Radius.circular(
                                      isMine ? 18 : 4,
                                    ),
                                    bottomRight: Radius.circular(
                                      isMine ? 4 : 18,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Display attachments
                                    if (hasAttachments)
                                      ClipRRect(
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(18),
                                          topRight: const Radius.circular(18),
                                          bottomLeft: hasContent
                                              ? Radius.zero
                                              : Radius.circular(
                                                  isMine ? 18 : 4,
                                                ),
                                          bottomRight: hasContent
                                              ? Radius.zero
                                              : Radius.circular(
                                                  isMine ? 4 : 18,
                                                ),
                                        ),
                                        child: _buildAttachmentsGrid(
                                          msg.attachments,
                                        ),
                                      ),
                                    // Text content and timestamp
                                    Padding(
                                      padding: EdgeInsets.only(
                                        left: 12,
                                        right: 12,
                                        top: hasAttachments ? 8 : 8,
                                        bottom: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          if (hasContent)
                                            Flexible(
                                              child: Text(
                                                msg.content,
                                                style: AppTypography.body
                                                    .withColor(_textPrimary),
                                              ),
                                            ),
                                          if (hasContent)
                                            const SizedBox(width: 6),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                msg.formattedTime(),
                                                style: AppTypography
                                                    .captionSmall
                                                    .withColor(_textMuted),
                                              ),
                                              if (isMine) ...[
                                                const SizedBox(width: 3),
                                                _buildMessageStatusIcon(msg),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    if (isMine) const SizedBox(width: 4),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleMessageSelection(String messageId) {
    setState(() {
      if (_selectedMessageIds.contains(messageId)) {
        _selectedMessageIds.remove(messageId);
        if (_selectedMessageIds.isEmpty) _isSelectionMode = false;
      } else {
        _selectedMessageIds.add(messageId);
      }
    });
  }

  /// WhatsApp-style input bar: single rounded pill, no blue focus line, mic/send toggle.
  /// Outer strip is light grey, inner field is pure white (like the screenshot).
  static const _inputBarBg = Color(
    0xFFF0F2F5,
  ); // WhatsApp-like bottom background
  static const _sendGreen = Color(0xFF25D366);

  Widget _buildInputBar() {
    final hasText = _messageController.text.trim().isNotEmpty;
    final hasFiles = _selectedFiles.isNotEmpty;
    final canSend = hasText || hasFiles;

    // If recording, show recording UI instead of normal input
    if (_isRecordingVoice) {
      return _buildRecordingInputBar();
    }

    return Container(
      padding: EdgeInsets.only(
        left: 8,
        right: 8,
        top: 4,
        bottom: MediaQuery.of(context).padding.bottom + 4,
      ),
      // Light grey strip across full width (same feel as WhatsApp bottom bar).
      color: _inputBarBg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasFiles) _buildSelectedFilesPreview(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Single rounded pill: emoji + text field + attach + camera (WhatsApp style)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    // White rounded pill like WhatsApp input.
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.black.withOpacity(0.03)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isEmojiPickerVisible = !_isEmojiPickerVisible;
                          });
                          if (_isEmojiPickerVisible) {
                            FocusScope.of(context).unfocus();
                          } else {
                            _inputFocusNode.requestFocus();
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.only(bottom: 6),
                          child: Icon(
                            Icons.emoji_emotions_outlined,
                            color: _textMuted,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: 28,
                            // Allow more vertical space for writing (like WhatsApp).
                            maxHeight: 140,
                          ),
                          child: TextField(
                            controller: _messageController,
                            focusNode: _inputFocusNode,
                            minLines: 1,
                            maxLines: 6,
                            textInputAction: TextInputAction.newline,
                            style: AppTypography.input
                                .withColor(_textPrimary)
                                .copyWith(fontSize: 16),
                            decoration: InputDecoration(
                              hintText: hasFiles
                                  ? 'Add a caption...'
                                  : 'Message',
                              hintStyle: AppTypography.inputHint
                                  .withColor(_textMuted)
                                  .copyWith(fontSize: 16),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(
                          Icons.attach_file,
                          color: _textMuted,
                          size: 22,
                        ),
                        splashRadius: 22,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: _showAttachmentOptions,
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.camera_alt_outlined,
                          color: _textMuted,
                          size: 22,
                        ),
                        splashRadius: 22,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: _takePhoto,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // WhatsApp: one button — mic when empty, green send when has content (no blue line)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: canSend ? _sendMessage : _toggleVoiceRecording,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: _sendGreen,
                    ),
                    child: Icon(
                      canSend ? Icons.send_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build preview of selected files
  Widget _buildSelectedFilesPreview() {
    return Container(
      height: 90,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _selectedFiles.length,
        itemBuilder: (context, index) {
          final file = _selectedFiles[index];
          final isVideo = _isVideoFile(file.path);
          final isVoice = _isVoiceFile(file.path);

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: isVideo
                      ? Container(
                          width: 90,
                          height: 90,
                          color: Colors.black87,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                Icons.play_circle_outline,
                                color: Colors.white.withOpacity(0.9),
                                size: 40,
                              ),
                            ],
                          ),
                        )
                      : isVoice
                      ? Container(
                          width: 90,
                          height: 90,
                          color: Colors.blue.shade100,
                          child: Icon(
                            Icons.mic,
                            color: Colors.blue.shade600,
                            size: 40,
                          ),
                        )
                      : Image.file(
                          file,
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 90,
                              height: 90,
                              color: Colors.grey.shade200,
                              child: const Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            );
                          },
                        ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () => _removeSelectedFile(index),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Colors.red.shade600,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _isVideoFile(String path) {
    final ext = path.split('.').last.toLowerCase();
    return ['mp4', 'mov', 'avi', 'webm', 'mkv', '3gp'].contains(ext);
  }

  /// Professional recording input bar (replaces normal input during recording)
  Widget _buildRecordingInputBar() {
    String recordingTime =
        '${(_recordingDurationSeconds ~/ 60).toString().padLeft(1, '0')}:${(_recordingDurationSeconds % 60).toString().padLeft(2, '0')}';

    // Calculate cancel state based on swipe distance (right swipe)
    bool isCancelled = _recordingSwipeOffset.dx > 80;

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      color: _inputBarBg,
      child: GestureDetector(
        onHorizontalDragUpdate: (details) {
          setState(() {
            _recordingSwipeOffset = Offset(
              (_recordingSwipeOffset.dx + details.delta.dx).clamp(0, 200),
              0,
            );
          });
        },
        onHorizontalDragEnd: (details) {
          if (_recordingSwipeOffset.dx > 80) {
            // Cancel recording
            _cancelVoiceRecording();
          } else {
            // Reset swipe offset with animation
            setState(() {
              _recordingSwipeOffset = Offset.zero;
            });
          }
        },
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: isCancelled ? Colors.red.shade50 : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isCancelled ? Colors.red.shade300 : Colors.grey.shade200,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Animated recording indicator
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _buildPulsingDot(),
              ),
              const SizedBox(width: 12),
              // Recording info
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCancelled ? 'Release to cancel' : 'Slide to cancel →',
                      style: AppTypography.bodySmall.copyWith(
                        color: isCancelled
                            ? Colors.red.shade700
                            : Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      recordingTime,
                      style: AppTypography.body.medium.copyWith(
                        color: _textPrimary,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // Stop button (on right side)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: _toggleVoiceRecording,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _sendGreen,
                      boxShadow: [
                        BoxShadow(
                          color: _sendGreen.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.stop_circle_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Animated pulsing dot for recording indicator
  Widget _buildPulsingDot() {
    return SizedBox(
      width: 12,
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer pulsing ring
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.red.withOpacity(0.3),
            ),
          ),
          // Inner solid dot
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  /// Simple emoji picker shown when tapping the emoji icon. No border (removes blue line).
  Widget _buildEmojiPicker() {
    const emojis = [
      '😀',
      '😁',
      '😂',
      '🤣',
      '😊',
      '😍',
      '😎',
      '😭',
      '😡',
      '👍',
      '🙏',
      '❤️',
      '🔥',
      '🎉',
      '✨',
    ];

    return Container(
      height: 260,
      // Transparent so no white/grey rectangle (square) is visible behind emojis.
      color: Colors.transparent,
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: emojis.length,
        itemBuilder: (context, index) {
          final emoji = emojis[index];
          return GestureDetector(
            onTap: () {
              final text = _messageController.text;
              _messageController.text = '$text$emoji';
              _messageController.selection = TextSelection.fromPosition(
                TextPosition(offset: _messageController.text.length),
              );
            },
            child: Center(
              child: Text(emoji, style: AppTypography.headingLarge),
            ),
          );
        },
      ),
    );
  }

  void _showBulkDeleteOptions(
    List<ChatMessage> selectedMessages,
    bool anyMine,
  ) {
    if (selectedMessages.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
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
                  'Delete ${selectedMessages.length} message${selectedMessages.length == 1 ? '' : 's'} for me',
                  style: AppTypography.body.medium,
                ),
                onTap: () {
                  Navigator.pop(context);
                  _deleteSelectedMessages(forEveryone: false);
                },
              ),
              if (anyMine)
                ListTile(
                  title: const Text(
                    'Delete for everyone',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteSelectedMessages(forEveryone: true);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteSelectedMessages({required bool forEveryone}) async {
    final otherId = widget.chat.otherUser?.id;
    final currentUserId = otherId == widget.chat.user1Id
        ? widget.chat.user2Id
        : widget.chat.user1Id;
    final toProcess = _messages
        .where(
          (m) =>
              _selectedMessageIds.contains(m.id) && !m.id.startsWith('temp-'),
        )
        .toList();

    if (toProcess.isEmpty) {
      _exitSelectionMode();
      return;
    }

    int deleted = 0;
    try {
      for (final msg in toProcess) {
        final isMine = msg.senderId == currentUserId;
        if (forEveryone && isMine) {
          await _chatService.deleteMessageForEveryone(msg.id);
        } else {
          await _chatService.deleteMessageForMe(msg.id);
        }
        deleted++;
      }
      if (!mounted) return;
      setState(() {
        for (final msg in toProcess) {
          _messages.removeWhere((m) => m.id == msg.id);
          _selectedMessageIds.remove(msg.id);
        }
        if (_selectedMessageIds.isEmpty) _isSelectionMode = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deleted == 1 ? 'Message deleted' : '$deleted messages deleted',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Show WhatsApp-style delete options: Delete for me / Delete for everyone.
  void _showDeleteOptions(ChatMessage msg, bool isMine) {
    // Cannot delete temporary (unsent) messages
    if (msg.id.startsWith('temp-')) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text(
                  'Delete for me',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(msg, forEveryone: false);
                },
              ),
              if (isMine)
                ListTile(
                  title: Text(
                    'Delete for everyone',
                    style: AppTypography.body.semiBold.withColor(
                      const Color(0xFFDC2626),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteMessage(msg, forEveryone: true);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteMessage(
    ChatMessage msg, {
    required bool forEveryone,
  }) async {
    try {
      if (forEveryone) {
        await _chatService.deleteMessageForEveryone(msg.id);
      } else {
        await _chatService.deleteMessageForMe(msg.id);
      }
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((m) => m.id == msg.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Message deleted',
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: AppTypography.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  /// Build grid of attachments for a message
  Widget _buildAttachmentsGrid(List<ChatAttachment> attachments) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    // Single attachment
    if (attachments.length == 1) {
      return _buildAttachmentWidget(attachments.first, fullWidth: true);
    }

    // Multiple attachments - show in grid
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: attachments.map((attachment) {
        return SizedBox(
          width: 120,
          height: 120,
          child: _buildAttachmentWidget(attachment, fullWidth: false),
        );
      }).toList(),
    );
  }

  /// Build single attachment widget with proper aspect ratio
  Widget _buildAttachmentWidget(
    ChatAttachment attachment, {
    required bool fullWidth,
  }) {
    final url = _chatService.getAttachmentUrl(attachment.url);

    if (attachment.isImage) {
      if (fullWidth) {
        return GestureDetector(
          onTap: () => _showFullScreenImage(url, attachment.name),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.85,
            ),
            child: Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: 200,
                  color: Colors.grey.shade200,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                          : null,
                      strokeWidth: 2,
                      color: _accentBlue,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 200,
                  color: Colors.grey.shade200,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.broken_image,
                        color: Colors.grey,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        attachment.name,
                        style: AppTypography.caption.withColor(Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      } else {
        // Multiple images - maintain aspect ratio in grid
        return GestureDetector(
          onTap: () => _showFullScreenImage(url, attachment.name),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                );
              },
            ),
          ),
        );
      }
    }

    if (attachment.isVideo) {
      if (fullWidth) {
        return GestureDetector(
          onTap: () => _playVideo(url),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.85,
            ),
            color: Colors.black87,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Video thumbnail or placeholder
                Container(
                  color: Colors.black,
                  child: Center(
                    child: Icon(
                      Icons.play_circle_fill,
                      color: Colors.white,
                      size: MediaQuery.of(context).size.width * 0.15,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 8,
                  right: 8,
                  child: Text(
                    attachment.name,
                    style: AppTypography.caption.withColor(Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        // Multiple videos in grid
        return GestureDetector(
          onTap: () => _playVideo(url),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  size: 40,
                ),
              ],
            ),
          ),
        );
      }
    }

    // Voice/Audio attachments
    if (attachment.isAudio) {
      return VoiceMessagePlayer(
        audioUrl: url,
        duration: _extractDurationFromName(attachment.name),
      );
    }

    // Other file types
    return Container(
      height: fullWidth ? 80 : null,
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade100,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.insert_drive_file, color: Colors.grey, size: 32),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  attachment.name,
                  style: AppTypography.bodySmall.medium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _formatFileSize(attachment.size),
                  style: AppTypography.caption.withColor(Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Show full screen image viewer
  void _showFullScreenImage(String url, String name) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: SharedAppBar(
            backgroundColor: Colors.black,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              name,
              style: AppTypography.appBarTitle.withColor(Colors.white),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                          : null,
                      color: Colors.white,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Play video (opens in a simple player)
  void _playVideo(String url) {
    // For now, show a snackbar - can be enhanced with video_player package
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Video playback coming soon',
          style: AppTypography.bodySmall.copyWith(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0F172A),
      ),
    );
  }

  /// Check if file is a voice/audio note
  bool _isVoiceFile(String path) {
    final ext = path.split('.').last.toLowerCase();
    return ['m4a', 'mp3', 'wav', 'aac', 'opus', 'flac', 'ogg'].contains(ext);
  }

  /// Extract duration from filename (or estimate from file size)
  /// Voice notes from the recorder are typically ~4KB per second in m4a format
  String _extractDurationFromName(String filename) {
    // TODO: Extract from filename if available
    // For now, return a placeholder - the VoiceMessagePlayer will get actual duration
    return '0:00';
  }

  /// Format file size to human readable string
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024)
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// WhatsApp-like message status icon for outgoing messages.
  /// - Single grey check: message sent (local optimistic)
  /// - Double grey check: delivered (saved on server, not read)
  /// - Double blue check: read
  Widget _buildMessageStatusIcon(ChatMessage msg) {
    // Temporary optimistic messages (id starts with 'temp-')
    if (msg.id.startsWith('temp-')) {
      return const Icon(Icons.check, size: 14, color: _textMuted);
    }

    // Persisted messages: use isRead flag
    if (msg.isRead) {
      // Read
      return Icon(Icons.done_all, size: 14, color: _accentBlue);
    } else {
      // Delivered but not yet read
      return const Icon(Icons.done_all, size: 14, color: _textMuted);
    }
  }
}
