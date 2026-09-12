import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/chat/chat_event.dart';
import 'package:unity/bloc/chat/chat_state.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/realtime_service.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatService _chatService;
  final ChatCacheService _cacheService;
  final RealtimeService _realtimeService;
  final Chat chat;
  Timer? _pollingTimer;

  ChatBloc({
    required ChatService chatService,
    required ChatCacheService cacheService,
    required RealtimeService realtimeService,
    required this.chat,
  })  : _chatService = chatService,
        _cacheService = cacheService,
        _realtimeService = realtimeService,
        super(const ChatState()) {
    on<ChatStarted>(_onStarted);
    on<MessageSent>(_onMessageSent);
    on<TypingStatusChanged>(_onTypingStatusChanged);
    on<SelectionModeToggled>(_onSelectionModeToggled);
    on<MessageSelected>(_onMessageSelected);
    on<BulkDeleteMessages>(_onBulkDeleteMessages);
    on<TypingStatusReceived>(_onTypingStatusReceived);
    on<MessageReceived>(_onMessageReceived);
    on<PollMessagesEvent>(_onPollMessages);
  }

  Future<void> _onStarted(ChatStarted event, Emitter<ChatState> emit) async {
    final cached = _cacheService.getCachedMessages(event.chatId);
    if (cached.isNotEmpty) {
      emit(state.copyWith(status: ChatStatus.loaded, messages: cached));
    } else {
      emit(state.copyWith(status: ChatStatus.loading));
    }

    try {
      final messages = await _chatService.getMessages(event.chatId);
      _cacheService.setCachedMessages(event.chatId, messages);
      emit(state.copyWith(status: ChatStatus.loaded, messages: messages, error: null));
    } catch (e) {
      debugPrint('[ChatBloc] getMessages failed: $e');
      if (state.messages.isEmpty) {
        emit(state.copyWith(status: ChatStatus.error, error: e.toString()));
      }
    }

    try {
      await _chatService.markChatRead(event.chatId);
    } catch (e) {
      debugPrint('[ChatBloc] markChatRead error (ignored): $e');
    }

    try {
      _realtimeService.subscribeToTyping(
        chatId: event.chatId,
        onTyping: ({required chatId, required userId, required isTyping}) {
          add(TypingStatusReceived(userId: userId, isTyping: isTyping));
        },
      );
    } catch (e) {
      debugPrint('[ChatBloc] subscribeToTyping error (ignored): $e');
    }

    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!isClosed) {
        add(const PollMessagesEvent());
      }
    });
  }

  Future<void> _onMessageSent(MessageSent event, Emitter<ChatState> emit) async {
    if (event.content.trim().isEmpty) return;
    try {
      final sentMsg = await _chatService.sendMessage(chat.id, event.content);
      final currentList = List<ChatMessage>.from(state.messages);
      if (!currentList.any((m) => m.id == sentMsg.id)) {
        currentList.add(sentMsg);
        _cacheService.setCachedMessages(chat.id, currentList);
        emit(state.copyWith(messages: currentList, error: null));
      }

      try {
        final messages = await _chatService.getMessages(chat.id);
        _cacheService.setCachedMessages(chat.id, messages);
        emit(state.copyWith(messages: messages, error: null));
      } catch (_) {}
    } catch (e) {
      debugPrint('[ChatBloc] sendMessage failed: $e');
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onPollMessages(PollMessagesEvent event, Emitter<ChatState> emit) async {
    try {
      final updated = await _chatService.getMessages(chat.id);
      _cacheService.setCachedMessages(chat.id, updated);
      emit(state.copyWith(messages: updated));

      final currentUserId = chat.otherUser?.id == chat.user1Id ? chat.user2Id : chat.user1Id;
      final hasUnreadFromOther = updated.any((m) => m.senderId != currentUserId && !m.isRead);
      if (hasUnreadFromOther) {
        await _chatService.markChatRead(chat.id);
      }
    } catch (_) {}
  }

  Future<void> _onTypingStatusChanged(TypingStatusChanged event, Emitter<ChatState> emit) async {
    try {
      if (event.isTyping) {
        await _chatService.startTyping(chat.id);
      } else {
        await _chatService.stopTyping(chat.id);
      }
    } catch (_) {}
  }

  void _onSelectionModeToggled(SelectionModeToggled event, Emitter<ChatState> emit) {
    final active = !state.isSelectionMode;
    final set = <String>{};
    if (active && event.messageId != null) {
      set.add(event.messageId!);
    }
    emit(state.copyWith(isSelectionMode: active, selectedMessageIds: set));
  }

  void _onMessageSelected(MessageSelected event, Emitter<ChatState> emit) {
    final set = Set<String>.from(state.selectedMessageIds);
    if (set.contains(event.messageId)) {
      set.remove(event.messageId);
    } else {
      set.add(event.messageId);
    }
    emit(state.copyWith(selectedMessageIds: set, isSelectionMode: set.isNotEmpty));
  }

  Future<void> _onBulkDeleteMessages(BulkDeleteMessages event, Emitter<ChatState> emit) async {
    try {
      for (final msg in event.messages) {
        if (event.forEveryone) {
          await _chatService.deleteMessageForEveryone(msg.id);
        } else {
          await _chatService.deleteMessageForMe(msg.id);
        }
      }
      final messages = await _chatService.getMessages(chat.id);
      _cacheService.setCachedMessages(chat.id, messages);
      emit(state.copyWith(messages: messages, isSelectionMode: false, selectedMessageIds: const {}));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  void _onTypingStatusReceived(TypingStatusReceived event, Emitter<ChatState> emit) {
    final otherUserId = chat.otherUser?.id;
    if (otherUserId != null && event.userId == otherUserId) {
      emit(state.copyWith(otherIsTyping: event.isTyping));
    }
  }

  void _onMessageReceived(MessageReceived event, Emitter<ChatState> emit) {
    _cacheService.addMessageToCache(chat.id, event.message);
    final current = List<ChatMessage>.from(state.messages);
    if (!current.any((m) => m.id == event.message.id)) {
      current.add(event.message);
      emit(state.copyWith(messages: current));
    } else {
      final messages = _cacheService.getCachedMessages(chat.id);
      emit(state.copyWith(messages: messages));
    }
  }

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    _realtimeService.unsubscribeFromChat(chat.id);
    return super.close();
  }
}
