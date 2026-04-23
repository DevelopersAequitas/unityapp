import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_chat/domain/usecases/get_leadership_messages.dart';
import 'package:unity/features/leadership_chat/domain/usecases/leadership_chat_usecases.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_cache_service.dart';

class LeadershipChatBloc extends Bloc<LeadershipChatEvent, LeadershipChatState> {
  final GetLeadershipMessages _getMessages;
  final SendLeadershipMessage _sendMessage;
  final DeleteLeadershipMessages _deleteMessages;
  final GetLeadershipMembership _getMembership;
  final VoiceRecordingService _voiceService;
  final LeadershipChatCacheService _cacheService;
  
  Timer? _pollingTimer;
  Timer? _recordingTimer;

  LeadershipChatBloc({
    required GetLeadershipMessages getMessages,
    required SendLeadershipMessage sendMessage,
    required DeleteLeadershipMessages deleteMessages,
    required GetLeadershipMembership getMembership,
    required VoiceRecordingService voiceService,
    required LeadershipChatCacheService cacheService,
  }) : _getMessages = getMessages,
       _sendMessage = sendMessage,
       _deleteMessages = deleteMessages,
       _getMembership = getMembership,
       _voiceService = voiceService,
       _cacheService = cacheService,
       super(LeadershipChatInitial()) {
    on<LoadLeadershipMessagesEvent>(_onLoadMessages);
    on<SendLeadershipMessageEvent>(_onSendMessage);
    on<PollLeadershipMessagesEvent>(_onPollMessages);
    on<LeadershipSelectionModeToggled>(_onSelectionModeToggled);
    on<LeadershipMessageSelected>(_onMessageSelected);
    on<DeleteLeadershipMessagesEvent>(_onDeleteMessages);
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

  Future<void> _onLoadMessages(LoadLeadershipMessagesEvent event, Emitter<LeadershipChatState> emit) async {
    final cachedMessages = _cacheService.getCachedMessages(event.circleId);
    
    // If we have cached messages, show them immediately but still refresh in background
    if (cachedMessages.isNotEmpty) {
      emit(LeadershipChatLoaded(
        circleId: event.circleId,
        messages: cachedMessages,
        isLeadershipMember: true, // Optimistic
        canSendMessage: true, // Optimistic
      ));
      _startPolling(event.circleId);
    } else {
      emit(LeadershipChatLoading());
    }

    try {
      final membersData = await _getMembership(event.circleId);
      final currentUser = membersData['current_user'] ?? membersData;
      final bool isLeadershipMember = currentUser['is_leadership_member'] == true || 
                                       currentUser['is_leadership_member']?.toString() == '1' ||
                                       membersData['is_leadership_member'] == true ||
                                       membersData['is_leadership_member']?.toString() == '1';
                                       
      final bool canSendMessage = currentUser['can_send_message'] == true || 
                                  currentUser['can_send_message']?.toString() == '1' ||
                                  membersData['can_send_message'] == true ||
                                  membersData['can_send_message']?.toString() == '1';

      if (!isLeadershipMember) {
        emit(LeadershipChatNotAuthorized());
        return;
      }

      final messages = await _getMessages(event.circleId, page: event.page);
      
      // Sort newest first for reverse ListView
      messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      _cacheService.setCachedMessages(event.circleId, messages);
      
      emit(LeadershipChatLoaded(
        circleId: event.circleId,
        messages: messages,
        isLeadershipMember: isLeadershipMember,
        canSendMessage: canSendMessage,
      ));

      if (cachedMessages.isEmpty) {
        _startPolling(event.circleId);
      }
    } catch (e) {
      if (state is! LeadershipChatLoaded) {
        emit(LeadershipChatError(e.toString()));
      }
    }
  }

  Future<void> _onSendMessage(SendLeadershipMessageEvent event, Emitter<LeadershipChatState> emit) async {
    if (state is! LeadershipChatLoaded) return;
    final currentState = state as LeadershipChatLoaded;
    
    emit(currentState.copyWith(isSending: true, selectedFiles: []));
    try {
      final newMessage = await _sendMessage(event.circleId, event.text, files: event.files);
      final updatedMessages = [newMessage, ...currentState.messages];
      
      // Sort newest first to ensure consistency
      updatedMessages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      _cacheService.setCachedMessages(event.circleId, updatedMessages);
      emit(currentState.copyWith(messages: updatedMessages, isSending: false));
    } catch (e) {
      emit(currentState.copyWith(isSending: false, error: e.toString()));
    }
  }

  Future<void> _onPollMessages(PollLeadershipMessagesEvent event, Emitter<LeadershipChatState> emit) async {
    if (state is! LeadershipChatLoaded) return;
    final currentState = state as LeadershipChatLoaded;
    try {
      final newMessages = await _getMessages(event.circleId, page: 1);
      if (newMessages.isNotEmpty) {
        // Sort newest first
        newMessages.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final existingIds = currentState.messages.map((m) => m.id).toSet();
        final actualNewMessages = newMessages.where((m) => !existingIds.contains(m.id)).toList();
        
        if (actualNewMessages.isNotEmpty) {
          final updatedMessages = [...actualNewMessages, ...currentState.messages];
          
          // Re-sort to be absolutely sure of the order
          updatedMessages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          
          _cacheService.setCachedMessages(event.circleId, updatedMessages);
          emit(currentState.copyWith(messages: updatedMessages));
        }
      }
    } catch (_) {}
  }

  void _onSelectionModeToggled(LeadershipSelectionModeToggled event, Emitter<LeadershipChatState> emit) {
    if (state is LeadershipChatLoaded) {
      final currentState = state as LeadershipChatLoaded;
      final isNewSelectionMode = !currentState.isSelectionMode;
      emit(currentState.copyWith(
        isSelectionMode: isNewSelectionMode,
        selectedMessageIds: event.messageId != null ? {event.messageId!} : {},
      ));
    }
  }

  void _onMessageSelected(LeadershipMessageSelected event, Emitter<LeadershipChatState> emit) {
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

  Future<void> _onDeleteMessages(DeleteLeadershipMessagesEvent event, Emitter<LeadershipChatState> emit) async {
    if (state is! LeadershipChatLoaded) return;
    final currentState = state as LeadershipChatLoaded;
    try {
      await _deleteMessages(currentState.circleId, event.messageIds, forEveryone: event.forEveryone);
      final updatedMessages = currentState.messages.where((m) => !event.messageIds.contains(m.id)).toList();
      _cacheService.setCachedMessages(currentState.circleId, updatedMessages);
      emit(currentState.copyWith(messages: updatedMessages, isSelectionMode: false, selectedMessageIds: {}));
    } catch (e) {
      emit(currentState.copyWith(error: 'Failed to delete messages: $e'));
    }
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
      await _voiceService.stopRecording();
      emit(currentState.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0));
    }
  }

  void _startPolling(String circleId) {
    _pollingTimer?.cancel();
    // Immediate poll to get latest messages right away
    add(PollLeadershipMessagesEvent(circleId: circleId));
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      add(PollLeadershipMessagesEvent(circleId: circleId));
    });
  }
}
