import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/services/event_bus_service.dart';
import 'package:unity/bloc/chat/bloc/chat_event.dart';
import 'package:unity/bloc/chat/bloc/chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatService _chatService;
  final ChatCacheService _cacheService;
  final RealtimeService _realtimeService;
  final VoiceRecordingService _voiceRecordingService;
  final PeerService _peerService;
  final Chat chat;
  
  Timer? _pollTimer;
  Timer? _recordingTimer;
  Timer? _typingTimer;

  ChatBloc({
    required ChatService chatService,
    required ChatCacheService cacheService,
    required RealtimeService realtimeService,
    required VoiceRecordingService voiceRecordingService,
    required PeerService peerService,
    required this.chat,
  })  : _chatService = chatService,
        _cacheService = cacheService,
        _realtimeService = realtimeService,
        _voiceRecordingService = voiceRecordingService,
        _peerService = peerService,
        super(const ChatState()) {
    on<ChatStarted>(_onChatStarted);
    on<MessagesRefreshed>(_onMessagesRefreshed);
    on<MessageSent>(_onMessageSent);
    on<TypingStatusChanged>(_onTypingStatusChanged);
    on<OtherTypingStatusChanged>(_onOtherTypingStatusChanged);
    on<FilesPicked>(_onFilesPicked);
    on<FileRemoved>(_onFileRemoved);
    on<EmojiPickerToggled>(_onEmojiPickerToggled);
    on<SelectionModeToggled>(_onSelectionModeToggled);
    on<MessageSelected>(_onMessageSelected);
    on<BulkDeleteMessages>(_onBulkDeleteMessages);
    on<VoiceRecordingStarted>(_onVoiceRecordingStarted);
    on<VoiceRecordingStopped>(_onVoiceRecordingStopped);
    on<VoiceRecordingCancelled>(_onVoiceRecordingCancelled);
    on<RecordingTimerUpdated>(_onRecordingTimerUpdated);
    on<BlockStatusRefreshed>(_onBlockStatusRefreshed);
    on<PeerUnblocked>(_onPeerUnblocked);

    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!isClosed) {
        add(const MessagesRefreshed());
      }
    });
    
    _setupRealtime();
  }

  void _setupRealtime() {
    runZonedGuarded(() {
      _realtimeService.subscribeToTyping(
        chatId: chat.id,
        onTyping: ({required String chatId, required String userId, required bool isTyping}) {
          if (isClosed) return;
          final otherId = chat.otherUser?.id;
          final currentUserId = otherId == chat.user1Id ? chat.user2Id : chat.user1Id;
          
          if (userId != currentUserId && chatId == chat.id) {
            add(OtherTypingStatusChanged(isTyping));
          }
        },
      ).catchError((e) {
        // Realtime non-critical
      });
    }, (error, stack) {
      debugPrint('[ChatBloc] Realtime zone error (ignored): $error');
    });
  }

  Future<void> _onChatStarted(ChatStarted event, Emitter<ChatState> emit) async {
    emit(state.copyWith(status: ChatStatus.loading));
    try {
      List<ChatMessage> msgs = _cacheService.getCachedMessages(chat.id);
      if (msgs.isEmpty) {
        msgs = await _chatService.getMessages(chat.id, page: 1, perPage: 100);
        _cacheService.addMessagesToCache(chat.id, msgs);
      }

      msgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final metadata = _calculateUnreadMetadata(msgs);

      emit(state.copyWith(
        status: ChatStatus.loaded,
        messages: msgs,
        unreadFromOtherCount: metadata.count,
        firstUnreadMessageId: metadata.firstId,
        currentPage: 1,
        hasReachedMax: true,
        isFetchingMore: false,
      ));

      await _chatService.markChatRead(chat.id);
      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));
      
      _fetchBlockStatus();
      
      add(const MessagesRefreshed());
    } catch (e) {
      emit(state.copyWith(status: ChatStatus.error, error: e.toString()));
    }
  }

  Future<void> _onMessagesRefreshed(MessagesRefreshed event, Emitter<ChatState> emit) async {
    if (state.status == ChatStatus.loading) return;
    
    try {
      final msgs = await _chatService.getMessages(chat.id, page: 1, perPage: 100);
      msgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      if (msgs.isEmpty && state.messages.isEmpty) return;

      final updatedMessages = _mergeMessages(state.messages, msgs, isRefresh: true);

      final hasChanged = updatedMessages.length != state.messages.length ||
          !_messageListsEqual(updatedMessages, state.messages);

      if (!hasChanged) return;

      _cacheService.replaceMessagesInCache(chat.id, updatedMessages);

      final metadata = _calculateUnreadMetadata(updatedMessages);
      emit(state.copyWith(
        messages: updatedMessages,
        unreadFromOtherCount: metadata.count,
        firstUnreadMessageId: metadata.firstId,
      ));

      if (metadata.count == 0) {
        EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));
      }
    } catch (_) {}
  }

  bool _messageListsEqual(List<ChatMessage> a, List<ChatMessage> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].isRead != b[i].isRead || a[i].content != b[i].content) {
        return false;
      }
    }
    return true;
  }



  List<ChatMessage> _mergeMessages(
    List<ChatMessage> existing,
    List<ChatMessage> fresh, {
    bool isRefresh = false,
  }) {
    if (fresh.isEmpty) {
      if (isRefresh) {
        // If the fresh page is completely empty, all messages on the server are deleted (for page 1).
        // Discard all except temporary sending messages.
        return existing.where((m) => m.id.startsWith('temp-')).toList();
      }
      return existing;
    }

    if (isRefresh) {
      final oldestFreshTime = fresh.last.createdAt;
      final freshMap = {for (var m in fresh) m.id: m};
      final List<ChatMessage> merged = [];

      // Filter existing messages: remove those within the timeframe of page 1
      // that are missing from the fresh page (which means they were deleted).
      for (final m in existing) {
        if (freshMap.containsKey(m.id)) {
          merged.add(freshMap[m.id]!);
        } else {
          final isTemp = m.id.startsWith('temp-');
          final isOlderThanFresh = !m.createdAt.isAfter(oldestFreshTime);
          if (isTemp || isOlderThanFresh) {
            merged.add(m);
          }
        }
      }

      // Add new fresh messages
      final existingIds = {for (var m in existing) m.id};
      for (final m in fresh) {
        if (!existingIds.contains(m.id)) {
          merged.add(m);
        }
      }

      merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return merged;
    } else {
      // Normal merge (for initial load or older history pages)
      final Map<String, ChatMessage> map = {for (var m in existing) m.id: m};
      for (var m in fresh) {
        map[m.id] = m;
      }
      final merged = map.values.toList();
      merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return merged;
    }
  }

  Future<void> _onMessageSent(MessageSent event, Emitter<ChatState> emit) async {
    final text = event.content.trim();
    final hasText = text.isNotEmpty;
    final hasFiles = state.selectedFiles.isNotEmpty;

    if (!hasText && !hasFiles) return;
    if (state.isSending) return;

    final otherId = chat.otherUser?.id;
    final currentUserId = otherId == chat.user1Id ? chat.user2Id : chat.user1Id;

    final tempMessage = ChatMessage(
      id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
      chatId: chat.id,
      senderId: currentUserId,
      content: hasText ? text : (hasFiles ? '[Sending media...]' : ''),
      isRead: false,
      createdAt: DateTime.now(),
      sender: chat.otherUser == null ? null : ChatUser(id: currentUserId, displayName: 'You', profilePhotoUrl: null),
    );

    final filesToSend = List<File>.from(state.selectedFiles);
    
    emit(state.copyWith(
      isSending: true,
      messages: [tempMessage, ...state.messages],
      selectedFiles: const [],
    ));

    try {
      final ChatMessage sent;
      if (hasFiles) {
        sent = await _chatService.sendMessageWithAttachments(chat.id, content: hasText ? text : null, files: filesToSend);
      } else {
        sent = await _chatService.sendMessage(chat.id, text);
      }

      final updatedMessages = state.messages.map((m) => m.id == tempMessage.id ? sent : m).toList();
      emit(state.copyWith(isSending: false, messages: updatedMessages));
      _cacheService.addMessageToCache(chat.id, sent);
    } catch (e) {
      final updatedMessages = state.messages.where((m) => m.id != tempMessage.id).toList();
      emit(state.copyWith(
        isSending: false, 
        messages: updatedMessages,
        selectedFiles: filesToSend, // Re-add files so user can try again
      ));
    }
  }

  void _onTypingStatusChanged(TypingStatusChanged event, Emitter<ChatState> emit) {
    if (event.isTyping) {
      if (!state.isTyping) {
        _chatService.startTyping(chat.id);
        emit(state.copyWith(isTyping: true));
      }
      
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 4), () {
        if (!isClosed) {
          add(const TypingStatusChanged(false));
        }
      });
    } else {
      if (state.isTyping) {
        _chatService.stopTyping(chat.id);
        emit(state.copyWith(isTyping: false));
      }
      _typingTimer?.cancel();
      _typingTimer = null;
    }
  }

  void _onOtherTypingStatusChanged(OtherTypingStatusChanged event, Emitter<ChatState> emit) {
    emit(state.copyWith(otherIsTyping: event.isTyping));
  }

  void _onFilesPicked(FilesPicked event, Emitter<ChatState> emit) {
    emit(state.copyWith(selectedFiles: [...state.selectedFiles, ...event.files]));
  }

  void _onFileRemoved(FileRemoved event, Emitter<ChatState> emit) {
    final updated = List<File>.from(state.selectedFiles)..removeAt(event.index);
    emit(state.copyWith(selectedFiles: updated));
  }

  void _onEmojiPickerToggled(EmojiPickerToggled event, Emitter<ChatState> emit) {
    emit(state.copyWith(isEmojiPickerVisible: !state.isEmojiPickerVisible));
  }

  void _onSelectionModeToggled(SelectionModeToggled event, Emitter<ChatState> emit) {
    if (state.isSelectionMode) {
      emit(state.copyWith(isSelectionMode: false, selectedMessageIds: const {}));
    } else {
      emit(state.copyWith(
        isSelectionMode: true, 
        selectedMessageIds: event.messageId != null ? {event.messageId!} : const {}
      ));
    }
  }

  void _onMessageSelected(MessageSelected event, Emitter<ChatState> emit) {
    final selected = Set<String>.from(state.selectedMessageIds);
    if (selected.contains(event.messageId)) {
      selected.remove(event.messageId);
      if (selected.isEmpty) {
        emit(state.copyWith(isSelectionMode: false, selectedMessageIds: const {}));
      } else {
        emit(state.copyWith(selectedMessageIds: selected));
      }
    } else {
      selected.add(event.messageId);
      emit(state.copyWith(selectedMessageIds: selected));
    }
  }

  Future<void> _onBulkDeleteMessages(BulkDeleteMessages event, Emitter<ChatState> emit) async {
    final otherId = chat.otherUser?.id;
    final currentUserId = otherId == chat.user1Id ? chat.user2Id : chat.user1Id;
    
    final messagesToDelete = event.messages.where((m) => !m.id.startsWith('temp-')).toList();
    if (messagesToDelete.isEmpty) {
      emit(state.copyWith(isSelectionMode: false, selectedMessageIds: const {}));
      return;
    }

    // Optimistically update the local list immediately
    final updatedMessages = state.messages.where((m) => !messagesToDelete.any((dm) => dm.id == m.id)).toList();
    emit(state.copyWith(
      isSelectionMode: false, 
      selectedMessageIds: const {},
      messages: updatedMessages,
    ));

    // Execute backend deletion in background
    try {
      for (final msg in messagesToDelete) {
        final isMine = msg.senderId == currentUserId;
        if (event.deleteForEveryone && isMine) {
          await _chatService.deleteMessageForEveryone(msg.id);
        } else {
          await _chatService.deleteMessageForMe(msg.id);
        }
      }
    } catch (e, stack) {
      debugPrint('[ChatBloc] Error deleting messages on backend: $e\n$stack');
    }
  }

  Future<void> _onVoiceRecordingStarted(VoiceRecordingStarted event, Emitter<ChatState> emit) async {
    try {
      await _voiceRecordingService.startRecording();
      emit(state.copyWith(isRecordingVoice: true, recordingDurationSeconds: 0));
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!isClosed) {
          add(RecordingTimerUpdated(timer.tick));
        }
      });
    } catch (_) {}
  }

  Future<void> _onVoiceRecordingStopped(VoiceRecordingStopped event, Emitter<ChatState> emit) async {
    _recordingTimer?.cancel();
    final file = await _voiceRecordingService.stopRecording();
    if (file != null) {
      emit(state.copyWith(
        isRecordingVoice: false, 
        recordingDurationSeconds: 0,
        selectedFiles: [...state.selectedFiles, file],
      ));
      add(const MessageSent(''));
    } else {
      emit(state.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0));
    }
  }

  Future<void> _onVoiceRecordingCancelled(VoiceRecordingCancelled event, Emitter<ChatState> emit) async {
    _recordingTimer?.cancel();
    await _voiceRecordingService.cancelRecording();
    emit(state.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0));
  }

  void _onRecordingTimerUpdated(RecordingTimerUpdated event, Emitter<ChatState> emit) {
    emit(state.copyWith(recordingDurationSeconds: event.duration));
  }

  _UnreadMetadata _calculateUnreadMetadata(List<ChatMessage> messages) {
    final otherId = chat.otherUser?.id;
    if (otherId == null) return const _UnreadMetadata(0, null);

    final unread = messages.where((m) => !m.isRead && m.senderId == otherId).toList();
    if (unread.isEmpty) return const _UnreadMetadata(0, null);

    return _UnreadMetadata(unread.length, unread.last.id);
  }

  void _onBlockStatusRefreshed(BlockStatusRefreshed event, Emitter<ChatState> emit) {
    emit(state.copyWith(
      isBlockedByMe: event.isBlockedByMe,
      hasBlockedMe: event.hasBlockedMe,
    ));
  }

  Future<void> _fetchBlockStatus() async {
    final otherId = chat.otherUser?.id;
    if (otherId == null) return;
    
    try {
      final status = await _peerService.getBlockStatus(otherId);
      if (status != null) {
        add(BlockStatusRefreshed(
          isBlockedByMe: status['is_blocked_by_me'] ?? false,
          hasBlockedMe: status['has_blocked_me'] ?? false,
        ));
      }
    } catch (_) {}
  }

  Future<void> _onPeerUnblocked(PeerUnblocked event, Emitter<ChatState> emit) async {
    final otherId = chat.otherUser?.id;
    if (otherId == null) return;
    
    try {
      final success = await _peerService.unblockPeer(otherId);
      if (success) {
        _fetchBlockStatus();
      }
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    _pollTimer?.cancel();
    _recordingTimer?.cancel();
    _typingTimer?.cancel();
    try {
      await _realtimeService.unsubscribeFromChat(chat.id);
    } catch (_) {
      // Ignore errors during cleanup
    }
    return super.close();
  }
}

class _UnreadMetadata {
  final int count;
  final String? firstId;
  const _UnreadMetadata(this.count, this.firstId);
}
