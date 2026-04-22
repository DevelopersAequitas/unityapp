import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/circle_chat_service.dart';

class CircleChatBloc extends Bloc<CircleChatEvent, CircleChatState> {
  final CircleChatService _chatService;
  Timer? _pollingTimer;

  CircleChatBloc({required CircleChatService chatService})
      : _chatService = chatService,
        super(CircleChatInitial()) {
    on<LoadCircleMessagesEvent>(_onLoadMessages);
    on<SendCircleMessageEvent>(_onSendMessage);
    on<PollCircleMessagesEvent>(_onPollMessages);
  }

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    return super.close();
  }

  Future<void> _onLoadMessages(
    LoadCircleMessagesEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) emit(CircleChatLoading());
    
    try {
      final result = await _chatService.getMessages(event.circleId, page: event.page);
      final messages = result['messages'] as List<CircleChatMessage>;
      // Sort oldest first
      messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      emit(CircleChatLoaded(messages: messages));
      
      _markRead(event.circleId, messages);

      // Start auto-polling
      _pollingTimer?.cancel();
      _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        add(PollCircleMessagesEvent(circleId: event.circleId));
      });
    } catch (e) {
      emit(CircleChatError(e.toString()));
    }
  }

  Future<void> _onSendMessage(
    SendCircleMessageEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;
    emit(currentState.copyWith(isSending: true));
    
    try {
      final newMessage = await _chatService.sendMessage(event.circleId, event.text);
      emit(CircleChatLoaded(messages: [newMessage, ...currentState.messages], isSending: false));
    } catch (e) {
      emit(currentState.copyWith(isSending: false, error: e.toString()));
    }
  }

  Future<void> _onPollMessages(
    PollCircleMessagesEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;
    
    try {
      final result = await _chatService.getMessages(event.circleId, page: 1);
      final newMessages = result['messages'] as List<CircleChatMessage>;
      // Sort oldest first
      newMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      
      if (newMessages.isNotEmpty && (currentState.messages.isEmpty || newMessages.last.id != currentState.messages.last.id)) {
        emit(CircleChatLoaded(messages: newMessages));
        _markRead(event.circleId, newMessages);
      }
    } catch (_) {}
  }

  void _markRead(String circleId, List<CircleChatMessage> messages) {
    final unreadIds = messages.where((m) => !m.isReadByMe && !m.isMine).map((m) => m.id).toList();
    if (unreadIds.isNotEmpty) _chatService.markAsRead(circleId, unreadIds);
  }
}
