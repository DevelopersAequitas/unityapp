import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';

import 'package:unity/services/auth_storage.dart';

class CircleChatBloc extends Bloc<CircleChatEvent, CircleChatState> {
  final CircleChatService _chatService;
  final VoiceRecordingService _voiceService;
  final CircleChatCacheService _cacheService;
  final AuthStorage _authStorage = AuthStorage();
  String? _currentUserId;
  Timer? _pollingTimer;
  Timer? _recordingTimer;

  CircleChatBloc({
    required CircleChatService chatService,
    required VoiceRecordingService voiceService,
    required CircleChatCacheService cacheService,
  }) : _chatService = chatService,
       _voiceService = voiceService,
       _cacheService = cacheService,
       super(CircleChatInitial()) {
    on<LoadCircleMessagesEvent>(_onLoadMessages);
    on<SendCircleMessageEvent>(_onSendMessage);
    on<PollCircleMessagesEvent>(_onPollMessages);
    on<FilesPickedEvent>(_onFilesPicked);
    on<FileRemovedEvent>(_onFileRemoved);
    on<VoiceRecordingStartedEvent>(_onRecordingStarted);
    on<VoiceRecordingStoppedEvent>(_onRecordingStopped);
    on<VoiceRecordingCancelledEvent>(_onRecordingCancelled);
    on<RecordingTimerUpdatedEvent>(_onRecordingTimerUpdated);
    on<CircleChatSelectionModeToggled>(_onSelectionModeToggled);
    on<CircleChatMessageSelected>(_onMessageSelected);
    on<DeleteCircleMessagesEvent>(_onDeleteMessages);
    on<LoadMoreCircleMessagesEvent>(_onLoadMoreMessages);
  }

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    _recordingTimer?.cancel();
    return super.close();
  }

  Future<void> _onLoadMessages(
    LoadCircleMessagesEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    final cachedMessages = _cacheService.getCachedMessages(event.circleId);
    if (cachedMessages.isNotEmpty) {
      emit(CircleChatLoaded(circleId: event.circleId, messages: cachedMessages));
      _startPolling(event.circleId);
    } else if (state is! CircleChatLoaded) {
      emit(CircleChatLoading());
    }

    try {
      _currentUserId ??= await _authStorage.getUserId();

      final result = await _chatService.getMessages(
        event.circleId,
        page: 1,
      );
      final freshMessages = result['messages'] as List<CircleChatMessage>;
      
      // Patch isMine
      final patchedFresh = _currentUserId == null ? freshMessages : freshMessages.map((m) {
        return m.copyWith(isMine: m.sender.id == _currentUserId);
      }).toList();

      final currentMessages = state is CircleChatLoaded 
          ? (state as CircleChatLoaded).messages 
          : cachedMessages;
          
      final updatedMessages = _mergeMessages(currentMessages, patchedFresh);
      
      _cacheService.setCachedMessages(event.circleId, updatedMessages);
      emit(CircleChatLoaded(
        circleId: event.circleId, 
        messages: updatedMessages,
        currentPage: 1,
        hasReachedMax: freshMessages.length < 20,
        isFetchingMore: false,
      ));

      _markRead(event.circleId, updatedMessages);

      if (cachedMessages.isEmpty) {
        _startPolling(event.circleId);
      }
    } catch (e) {
      if (state is! CircleChatLoaded) {
        emit(CircleChatError(e.toString()));
      }
    }
  }

  Future<void> _onLoadMoreMessages(
    LoadMoreCircleMessagesEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;

    if (currentState.hasReachedMax || currentState.isFetchingMore) return;

    emit(currentState.copyWith(isFetchingMore: true));

    try {
      final nextPage = currentState.currentPage + 1;
      final result = await _chatService.getMessages(
        event.circleId,
        page: nextPage,
      );
      final freshMessages = result['messages'] as List<CircleChatMessage>;

      if (freshMessages.isEmpty) {
        emit(currentState.copyWith(hasReachedMax: true, isFetchingMore: false));
      } else {
        // Patch isMine
        final patchedFresh = _currentUserId == null ? freshMessages : freshMessages.map((m) {
          return m.copyWith(isMine: m.sender.id == _currentUserId);
        }).toList();

        final updatedMessages = _mergeMessages(currentState.messages, patchedFresh);
        emit(currentState.copyWith(
          messages: updatedMessages,
          currentPage: nextPage,
          isFetchingMore: false,
          hasReachedMax: freshMessages.length < 20,
        ));
        _markRead(event.circleId, freshMessages);
      }
    } catch (e) {
      emit(currentState.copyWith(isFetchingMore: false));
    }
  }


  Future<void> _onSendMessage(
    SendCircleMessageEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;

    final text = event.text.trim();
    if (text.isEmpty && currentState.selectedFiles.isEmpty) return;
    if (currentState.isSending) return;

    final filesToSend = List<File>.from(currentState.selectedFiles);
    emit(currentState.copyWith(isSending: true, selectedFiles: []));

    try {
      CircleChatMessage newMessage;
      if (filesToSend.isNotEmpty) {
        newMessage = await _chatService.sendCircleMessageWithFiles(
          event.circleId,
          text.isEmpty ? null : text,
          filesToSend,
        );
      } else {
        newMessage = await _chatService.sendMessage(event.circleId, text);
      }

      // Ensure the new message is marked as mine immediately
      final patchedNewMessage = newMessage.copyWith(isMine: true);
      final updatedMessages = [patchedNewMessage, ...currentState.messages];
      _cacheService.setCachedMessages(event.circleId, updatedMessages);
      
      emit(
        currentState.copyWith(
          messages: updatedMessages,
          isSending: false,
          selectedFiles: [],
        ),
      );
    } catch (e) {
      emit(currentState.copyWith(
        isSending: false, 
        error: e.toString(),
        selectedFiles: filesToSend,
      ));
    }
  }

  void _onFilesPicked(FilesPickedEvent event, Emitter<CircleChatState> emit) {
    if (state is CircleChatLoaded) {
      final currentState = state as CircleChatLoaded;
      emit(
        currentState.copyWith(
          selectedFiles: [...currentState.selectedFiles, ...event.files],
        ),
      );
    }
  }

  void _onFileRemoved(FileRemovedEvent event, Emitter<CircleChatState> emit) {
    if (state is CircleChatLoaded) {
      final currentState = state as CircleChatLoaded;
      final updatedFiles = List<File>.from(currentState.selectedFiles)
        ..removeAt(event.index);
      emit(currentState.copyWith(selectedFiles: updatedFiles));
    }
  }

  Future<void> _onRecordingStarted(
    VoiceRecordingStartedEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;

    try {
      await _voiceService.startRecording();
      emit(
        currentState.copyWith(
          isRecordingVoice: true,
          recordingDurationSeconds: 0,
        ),
      );

      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        add(RecordingTimerUpdatedEvent(timer.tick));
      });
    } catch (e) {
      emit(currentState.copyWith(error: 'Failed to start recording: $e'));
    }
  }

  Future<void> _onRecordingStopped(
    VoiceRecordingStoppedEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;

    _recordingTimer?.cancel();
    try {
      final file = await _voiceService.stopRecording();
      if (file != null) {
        // Option 1: Just add to selection (what I had before)
        // Option 2: Auto-send (WhatsApp style)
        // Let's do Auto-send for voice notes as they are usually sent immediately.
        emit(
          currentState.copyWith(
            isRecordingVoice: false,
            selectedFiles: [file],
            recordingDurationSeconds: 0,
          ),
        );

        // Auto-send voice note
        add(SendCircleMessageEvent(circleId: currentState.circleId, text: ''));
      } else {
        emit(
          currentState.copyWith(
            isRecordingVoice: false,
            recordingDurationSeconds: 0,
          ),
        );
      }
    } catch (e) {
      emit(
        currentState.copyWith(
          isRecordingVoice: false,
          error: 'Failed to stop recording: $e',
        ),
      );
    }
  }

  Future<void> _onRecordingCancelled(
    VoiceRecordingCancelledEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;

    _recordingTimer?.cancel();
    await _voiceService.cancelRecording();
    emit(
      currentState.copyWith(
        isRecordingVoice: false,
        recordingDurationSeconds: 0,
      ),
    );
  }

  void _onRecordingTimerUpdated(
    RecordingTimerUpdatedEvent event,
    Emitter<CircleChatState> emit,
  ) {
    if (state is CircleChatLoaded) {
      final currentState = state as CircleChatLoaded;
      emit(currentState.copyWith(recordingDurationSeconds: event.duration));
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
      final freshMessages = result['messages'] as List<CircleChatMessage>;
      
      if (freshMessages.isNotEmpty) {
        // Patch isMine for polled messages
        final patchedFresh = _currentUserId == null ? freshMessages : freshMessages.map((m) {
          return m.copyWith(isMine: m.sender.id == _currentUserId);
        }).toList();

        final updatedMessages = _mergeMessages(currentState.messages, patchedFresh);
        
        if (updatedMessages.length != currentState.messages.length || 
            updatedMessages.first.id != currentState.messages.first.id) {
          _cacheService.setCachedMessages(event.circleId, updatedMessages);
          emit(currentState.copyWith(messages: updatedMessages));
          _markRead(event.circleId, updatedMessages);
        }
      }
    } catch (_) {}
  }

  List<CircleChatMessage> _mergeMessages(List<CircleChatMessage> existing, List<CircleChatMessage> fresh) {
    if (fresh.isEmpty) return existing;
    
    final Map<String, CircleChatMessage> mergeMap = {for (var m in existing) m.id: m};
    for (var m in fresh) {
      mergeMap[m.id] = m;
    }
    
    final mergedList = mergeMap.values.toList();
    mergedList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return mergedList;
  }

  void _markRead(String circleId, List<CircleChatMessage> messages) {
    final unreadIds = messages
        .where((m) => !m.isReadByMe && !m.isMine)
        .map((m) => m.id)
        .toList();
    if (unreadIds.isNotEmpty) _chatService.markAsRead(circleId, unreadIds);
  }

  void _onSelectionModeToggled(
    CircleChatSelectionModeToggled event,
    Emitter<CircleChatState> emit,
  ) {
    if (state is CircleChatLoaded) {
      final currentState = state as CircleChatLoaded;
      final isNewSelectionMode = !currentState.isSelectionMode;
      final newSelectedIds = event.messageId != null ? {event.messageId!} : <String>{};
      
      emit(currentState.copyWith(
        isSelectionMode: isNewSelectionMode,
        selectedMessageIds: isNewSelectionMode ? newSelectedIds : {},
      ));
    }
  }

  void _onMessageSelected(
    CircleChatMessageSelected event,
    Emitter<CircleChatState> emit,
  ) {
    if (state is CircleChatLoaded) {
      final currentState = state as CircleChatLoaded;
      final newSelectedIds = Set<String>.from(currentState.selectedMessageIds);
      
      if (newSelectedIds.contains(event.messageId)) {
        newSelectedIds.remove(event.messageId);
        // If nothing selected anymore, exit selection mode? 
        // WhatsApp usually keeps it open until back button or cancel.
      } else {
        newSelectedIds.add(event.messageId);
      }
      
      emit(currentState.copyWith(selectedMessageIds: newSelectedIds));
    }
  }

  Future<void> _onDeleteMessages(
    DeleteCircleMessagesEvent event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state is! CircleChatLoaded) return;
    final currentState = state as CircleChatLoaded;

    try {
      for (final messageId in event.messageIds) {
        if (event.forEveryone) {
          await _chatService.deleteForEveryone(currentState.circleId, messageId);
        } else {
          await _chatService.deleteForMe(currentState.circleId, messageId);
        }
      }

      // Update local state by removing deleted messages or marking them as deleted
      final updatedMessages = currentState.messages.where((m) {
        return !event.messageIds.contains(m.id);
      }).toList();

      _cacheService.setCachedMessages(currentState.circleId, updatedMessages);
      
      emit(currentState.copyWith(
        messages: updatedMessages,
        isSelectionMode: false,
        selectedMessageIds: {},
      ));
    } catch (e) {
      emit(currentState.copyWith(error: 'Failed to delete messages: $e'));
    }
  }
  void _startPolling(String circleId) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      add(PollCircleMessagesEvent(circleId: circleId));
    });
  }
}
