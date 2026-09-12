import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/circle_chat_service.dart';

class CircleChatBloc extends Bloc<CircleChatEvent, CircleChatState> {
  final CircleChatService _chatService;
  final CircleChatCacheService _cacheService;
  Timer? _pollingTimer;

  CircleChatBloc({
    required CircleChatService chatService,
    required CircleChatCacheService cacheService,
  })  : _chatService = chatService,
        _cacheService = cacheService,
        super(CircleChatInitial()) {
    on<LoadCircleMessagesEvent>(_onLoadMessages);
    on<SendCircleMessageEvent>(_onSendMessage);
    on<PollCircleMessagesEvent>(_onPollMessages);
    on<CircleChatSelectionModeToggled>(_onSelectionModeToggled);
    on<CircleChatMessageSelected>(_onMessageSelected);
    on<DeleteCircleMessagesEvent>(_onDeleteMessages);
  }

  Future<void> _onLoadMessages(LoadCircleMessagesEvent event, Emitter<CircleChatState> emit) async {
    final cached = _cacheService.getCachedMessages(event.circleId);
    if (cached.isNotEmpty) {
      emit(CircleChatLoaded(circleId: event.circleId, messages: cached));
    } else {
      emit(CircleChatLoading());
    }

    try {
      final result = await _chatService.getMessages(event.circleId);
      final messages = result['messages'] as List<CircleChatMessage>;
      _cacheService.setCachedMessages(event.circleId, messages);
      emit(CircleChatLoaded(circleId: event.circleId, messages: messages));
      _startPolling(event.circleId);
      final messageIds = messages.map((m) => m.id).toList();
      if (messageIds.isNotEmpty) {
        await _chatService.markAsRead(event.circleId, messageIds);
      }
    } catch (e) {
      if (state is! CircleChatLoaded) {
        final raw = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        final cleanMsg = raw.replaceFirst(RegExp(r'^Failed to load circle messages:\s*'), '');
        emit(CircleChatError(cleanMsg));
      }
    }
  }

  Future<void> _onSendMessage(SendCircleMessageEvent event, Emitter<CircleChatState> emit) async {
    final s = state;
    if (s is! CircleChatLoaded) return;
    try {
      await _chatService.sendMessage(event.circleId, event.messageText);
      final result = await _chatService.getMessages(event.circleId);
      final messages = result['messages'] as List<CircleChatMessage>;
      _cacheService.setCachedMessages(event.circleId, messages);
      emit(s.copyWith(messages: messages));
    } catch (e) {
      final raw = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      final cleanMsg = raw.replaceFirst(RegExp(r'^Failed to send circle message:\s*'), '');
      emit(s.copyWith(error: cleanMsg));
    }
  }

  Future<void> _onPollMessages(PollCircleMessagesEvent event, Emitter<CircleChatState> emit) async {
    final s = state;
    if (s is! CircleChatLoaded) return;
    try {
      final result = await _chatService.getMessages(event.circleId);
      final messages = result['messages'] as List<CircleChatMessage>;
      _cacheService.setCachedMessages(event.circleId, messages);
      emit(s.copyWith(messages: messages));
    } catch (_) {}
  }

  void _onSelectionModeToggled(CircleChatSelectionModeToggled event, Emitter<CircleChatState> emit) {
    final s = state;
    if (s is! CircleChatLoaded) return;
    final active = !s.isSelectionMode;
    final set = <String>{};
    if (active && event.messageId != null) {
      set.add(event.messageId!);
    }
    emit(s.copyWith(isSelectionMode: active, selectedMessageIds: set));
  }

  void _onMessageSelected(CircleChatMessageSelected event, Emitter<CircleChatState> emit) {
    final s = state;
    if (s is! CircleChatLoaded) return;
    final set = Set<String>.from(s.selectedMessageIds);
    if (set.contains(event.messageId)) {
      set.remove(event.messageId);
    } else {
      set.add(event.messageId);
    }
    emit(s.copyWith(selectedMessageIds: set, isSelectionMode: set.isNotEmpty));
  }

  Future<void> _onDeleteMessages(DeleteCircleMessagesEvent event, Emitter<CircleChatState> emit) async {
    final s = state;
    if (s is! CircleChatLoaded) return;
    try {
      for (final id in event.messageIds) {
        if (event.forEveryone) {
          await _chatService.deleteForEveryone(s.circleId, id);
        } else {
          await _chatService.deleteForMe(s.circleId, id);
        }
      }
      final result = await _chatService.getMessages(s.circleId);
      final messages = result['messages'] as List<CircleChatMessage>;
      _cacheService.setCachedMessages(s.circleId, messages);
      emit(s.copyWith(messages: messages, isSelectionMode: false, selectedMessageIds: const {}));
    } catch (e) {
      final raw = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      final cleanMsg = raw.replaceFirst(RegExp(r'^Failed to delete circle message[s]?:\s*'), '');
      emit(s.copyWith(error: cleanMsg));
    }
  }

  void _startPolling(String circleId) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      add(PollCircleMessagesEvent(circleId: circleId));
    });
  }

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    return super.close();
  }
}
