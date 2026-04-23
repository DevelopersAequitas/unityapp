import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_event.dart';
import 'package:unity/bloc/leadership_chat/leadership_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/circle_leadership_chat_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/voice_recording_service.dart';

class LeadershipChatBloc extends Bloc<LeadershipChatEvent, LeadershipChatState> {
  final CircleLeadershipChatService _chatService;
  final CircleChatCacheService _cacheService;
  final VoiceRecordingService _voiceService;
  Timer? _pollingTimer;
  Timer? _recordingTimer;

  LeadershipChatBloc({
    required CircleLeadershipChatService chatService,
    required CircleChatCacheService cacheService,
    required VoiceRecordingService voiceService,
  }) : _chatService = chatService,
       _cacheService = cacheService,
       _voiceService = voiceService,
       super(LeadershipChatInitial()) {
    on<LoadLeadershipMessagesEvent>(_onLoadMessages);
    on<SendLeadershipMessageEvent>(_onSendMessage);
    on<PollLeadershipMessagesEvent>(_onPollMessages);
    on<LeadershipSelectionModeToggled>(_onSelectionModeToggled);
    on<LeadershipMessageSelected>(_onMessageSelected);
    on<DeleteLeadershipMessagesEvent>(_onDeleteMessages);
    
    // Multimedia handlers
    on<LeadershipFilesPickedEvent>(_onFilesPicked);
    on<LeadershipFileRemovedEvent>(_onFileRemoved);
    on<LeadershipVoiceRecordingStartedEvent>(_onRecordingStarted);
    on<LeadershipVoiceRecordingStoppedEvent>(_onRecordingStopped);
    on<LeadershipVoiceRecordingCancelledEvent>(_onRecordingCancelled);
    on<LeadershipVoiceRecordingDurationUpdatedEvent>(_onRecordingTimerUpdated);
  }

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    _recordingTimer?.cancel();
    return super.close();
  }

  void _onFilesPicked(LeadershipFilesPickedEvent event, Emitter<LeadershipChatState> emit) {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      emit(currentState.copyWith(selectedFiles: [...currentState.selectedFiles, ...event.files]));
    }
  }

  void _onFileRemoved(LeadershipFileRemovedEvent event, Emitter<LeadershipChatState> emit) {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      final updatedFiles = List<File>.from(currentState.selectedFiles)..removeAt(event.index);
      emit(currentState.copyWith(selectedFiles: updatedFiles));
    }
  }

  Future<void> _onRecordingStarted(LeadershipVoiceRecordingStartedEvent event, Emitter<LeadershipChatState> emit) async {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      try {
        await _voiceService.startRecording();
        emit(currentState.copyWith(isRecordingVoice: true, recordingDurationSeconds: 0));
        _recordingTimer?.cancel();
        _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          add(LeadershipVoiceRecordingDurationUpdatedEvent(timer.tick));
        });
      } catch (e) {
        emit(currentState.copyWith(error: "Recording failed: $e"));
      }
    }
  }

  void _onRecordingTimerUpdated(LeadershipVoiceRecordingDurationUpdatedEvent event, Emitter<LeadershipChatState> emit) {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      emit(currentState.copyWith(recordingDurationSeconds: event.duration));
    }
  }

  Future<void> _onRecordingStopped(LeadershipVoiceRecordingStoppedEvent event, Emitter<LeadershipChatState> emit) async {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      _recordingTimer?.cancel();
      try {
        final file = await _voiceService.stopRecording();
        if (file != null) {
          add(LeadershipFilesPickedEvent([file]));
          // Auto-send voice note
          add(SendLeadershipMessageEvent(circleId: currentState.circleId, text: '', files: [file]));
        }
        emit(currentState.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0));
      } catch (e) {
        emit(currentState.copyWith(isRecordingVoice: false, error: "Recording failed: $e"));
      }
    }
  }

  Future<void> _onRecordingCancelled(LeadershipVoiceRecordingCancelledEvent event, Emitter<LeadershipChatState> emit) async {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      _recordingTimer?.cancel();
      await _voiceService.stopRecording(); // Discard the file
      emit(currentState.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0));
    }
  }

  Future<void> _onLoadMessages(
    LoadLeadershipMessagesEvent event,
    Emitter<LeadershipChatState> emit,
  ) async {
    if (state is! LeadershipChatLoaded) {
      final cachedMessages = _cacheService.getCachedLeadershipMessages(event.circleId);
      if (cachedMessages.isNotEmpty) {
        emit(LeadershipChatLoaded(
          circleId: event.circleId,
          messages: cachedMessages,
          isLeadershipMember: true, // Assume true if we have cache, will verify
          canSendMessage: true,      // Assume true if we have cache, will verify
        ));
      } else {
        emit(LeadershipChatLoading());
      }
    }

    try {
      // First check membership
      final membersData = await _chatService.getLeadershipMembers(event.circleId);
      final currentUser = membersData['current_user'];
      final bool isLeadershipMember = currentUser['is_leadership_member'] ?? false;
      final bool canSendMessage = currentUser['can_send_message'] ?? false;

      if (!isLeadershipMember) {
        emit(LeadershipChatNotAuthorized());
        return;
      }

      final result = await _chatService.getMessages(
        event.circleId,
        page: event.page,
      );
      final messages = result['messages'] as List<CircleChatMessage>;
      // Sort newest first
      messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _cacheService.setCachedLeadershipMessages(event.circleId, messages);
      emit(LeadershipChatLoaded(
        circleId: event.circleId,
        messages: messages,
        isLeadershipMember: isLeadershipMember,
        canSendMessage: canSendMessage,
      ));

      _markRead(event.circleId, messages);

      // Start polling
      _pollingTimer?.cancel();
      _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        add(PollLeadershipMessagesEvent(circleId: event.circleId));
      });
    } catch (e) {
      emit(LeadershipChatError(e.toString()));
    }
  }

  Future<void> _onSendMessage(
    SendLeadershipMessageEvent event,
    Emitter<LeadershipChatState> emit,
  ) async {
    if (state is! LeadershipChatLoaded) return;
    final currentState = state as LeadershipChatLoaded;

    final text = event.text.trim();
    final hasFiles = event.files != null && event.files!.isNotEmpty;
    
    if (text.isEmpty && !hasFiles) return;
    if (currentState.isSending || !currentState.canSendMessage) return;

    emit(currentState.copyWith(isSending: true, selectedFiles: []));

    try {
      final newMessage = await _chatService.sendMessage(
        event.circleId, 
        text,
        files: event.files,
      );
      final updatedMessages = [newMessage, ...currentState.messages];
      _cacheService.setCachedLeadershipMessages(event.circleId, updatedMessages);
      
      emit(
        currentState.copyWith(
          messages: updatedMessages,
          isSending: false,
          selectedFiles: [],
        ),
      );
    } catch (e) {
      emit(currentState.copyWith(isSending: false, error: e.toString()));
    }
  }

  Future<void> _onPollMessages(
    PollLeadershipMessagesEvent event,
    Emitter<LeadershipChatState> emit,
  ) async {
    if (state is! LeadershipChatLoaded) return;
    final currentState = state as LeadershipChatLoaded;

    try {
      final result = await _chatService.getMessages(event.circleId, page: 1);
      final newMessages = result['messages'] as List<CircleChatMessage>;
      newMessages.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (newMessages.isNotEmpty &&
          (currentState.messages.isEmpty ||
              newMessages.first.id != currentState.messages.first.id)) {
        _cacheService.setCachedLeadershipMessages(event.circleId, newMessages);
        emit(currentState.copyWith(messages: newMessages));
        _markRead(event.circleId, newMessages);
      }
    } catch (_) {}
  }

  void _onSelectionModeToggled(
    LeadershipSelectionModeToggled event,
    Emitter<LeadershipChatState> emit,
  ) {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      final isNewSelectionMode = !currentState.isSelectionMode;
      final newSelectedIds = event.messageId != null ? {event.messageId!} : <String>{};
      
      emit(currentState.copyWith(
        isSelectionMode: isNewSelectionMode,
        selectedMessageIds: isNewSelectionMode ? newSelectedIds : {},
      ));
    }
  }

  void _onMessageSelected(
    LeadershipMessageSelected event,
    Emitter<LeadershipChatState> emit,
  ) {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      final newSelectedIds = Set<String>.from(currentState.selectedMessageIds);
      
      if (newSelectedIds.contains(event.messageId)) {
        newSelectedIds.remove(event.messageId);
      } else {
        newSelectedIds.add(event.messageId);
      }
      
      emit(currentState.copyWith(selectedMessageIds: newSelectedIds));
    }
  }

  Future<void> _onDeleteMessages(
    DeleteLeadershipMessagesEvent event,
    Emitter<LeadershipChatState> emit,
  ) async {
    if (state is! LeadershipChatLoaded) return;
    final currentState = state as LeadershipChatLoaded;

    try {
      for (final messageId in event.messageIds) {
        if (event.forEveryone) {
          await _chatService.deleteForEveryone(currentState.circleId, messageId);
        } else {
          await _chatService.deleteForMe(currentState.circleId, messageId);
        }
      }

      final updatedMessages = currentState.messages.where((m) {
        return !event.messageIds.contains(m.id);
      }).toList();

      _cacheService.setCachedLeadershipMessages(currentState.circleId, updatedMessages);
      
      emit(currentState.copyWith(
        messages: updatedMessages,
        isSelectionMode: false,
        selectedMessageIds: {},
      ));
    } catch (e) {
      emit(currentState.copyWith(error: 'Failed to delete messages: $e'));
    }
  }

  void _markRead(String circleId, List<CircleChatMessage> messages) {
    final unreadIds = messages
        .where((m) => !m.isMine) // Simplification for leadership chat
        .map((m) => m.id)
        .toList();
    if (unreadIds.isNotEmpty) _chatService.markAsRead(circleId, unreadIds);
  }
}
