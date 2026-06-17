import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/services/event_bus_service.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';

class CircleChatBloc extends Bloc<CircleChatEvent, CircleChatState> {
  final ChatService _chatService;
  final VoiceRecordingService _voiceRecordingService;
  final String circleId;

  Timer? _pollTimer;
  Timer? _recordingTimer;

  CircleChatBloc({
    required ChatService chatService,
    required VoiceRecordingService voiceRecordingService,
    required this.circleId,
    bool initialIsLeadership = false,
  }) : _chatService = chatService,
       _voiceRecordingService = voiceRecordingService,
       super(CircleChatState(isLeadership: initialIsLeadership)) {
    on<CircleChatStarted>(_onCircleChatStarted);
    on<CircleMessagesRefreshed>(_onCircleMessagesRefreshed);
    on<CircleMessageSent>(_onCircleMessageSent);
    on<CircleFilesPicked>(_onCircleFilesPicked);
    on<CircleFileRemoved>(_onCircleFileRemoved);
    on<CircleSelectionModeToggled>(_onCircleSelectionModeToggled);
    on<CircleMessageSelected>(_onCircleMessageSelected);
    on<CircleBulkDeleteMessages>(_onCircleBulkDeleteMessages);
    on<CircleVoiceRecordingStarted>(_onCircleVoiceRecordingStarted);
    on<CircleVoiceRecordingStopped>(_onCircleVoiceRecordingStopped);
    on<CircleVoiceRecordingCancelled>(_onCircleVoiceRecordingCancelled);
    on<CircleRecordingTimerUpdated>(_onCircleRecordingTimerUpdated);
    on<CircleLoadMoreMessages>(_onCircleLoadMoreMessages);
    on<CircleChatModeChanged>(_onCircleChatModeChanged);

    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!isClosed) {
        add(const CircleMessagesRefreshed());
      }
    });
  }

  Future<void> _onCircleChatStarted(
    CircleChatStarted event,
    Emitter<CircleChatState> emit,
  ) async {
    emit(state.copyWith(status: CircleChatStatus.loading));
    try {
      final List<ChatMessage> msgs;
      if (state.isLeadership) {
        msgs = await _chatService.getCircleLeadershipMessages(
          circleId,
          page: 1,
          perPage: 30,
        );
      } else {
        msgs = await _chatService.getCircleMessages(
          circleId,
          page: 1,
          perPage: 30,
        );
      }
      msgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      emit(
        state.copyWith(
          status: CircleChatStatus.loaded,
          messages: msgs,
          currentPage: 1,
          hasReachedMax: msgs.length < 30,
          isFetchingMore: false,
        ),
      );

      EventBusService.instance.emit(AppEvent(AppEventType.refreshAll));
      add(const CircleMessagesRefreshed());
    } catch (e) {
      emit(state.copyWith(status: CircleChatStatus.error, error: e.toString()));
    }
  }

  Future<void> _onCircleChatModeChanged(
    CircleChatModeChanged event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state.isLeadership == event.isLeadership) return;

    emit(
      state.copyWith(
        status: CircleChatStatus.loading,
        isLeadership: event.isLeadership,
        messages: const [],
        currentPage: 1,
        hasReachedMax: false,
      ),
    );

    try {
      final List<ChatMessage> msgs;
      if (event.isLeadership) {
        msgs = await _chatService.getCircleLeadershipMessages(
          circleId,
          page: 1,
          perPage: 30,
        );
      } else {
        msgs = await _chatService.getCircleMessages(
          circleId,
          page: 1,
          perPage: 30,
        );
      }
      msgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      emit(
        state.copyWith(
          status: CircleChatStatus.loaded,
          messages: msgs,
          currentPage: 1,
          hasReachedMax: msgs.length < 30,
          isFetchingMore: false,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: CircleChatStatus.error, error: e.toString()));
    }
  }

  Future<void> _onCircleMessagesRefreshed(
    CircleMessagesRefreshed event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state.status == CircleChatStatus.loading) return;

    try {
      final List<ChatMessage> msgs;
      if (state.isLeadership) {
        msgs = await _chatService.getCircleLeadershipMessages(
          circleId,
          page: 1,
          perPage: 30,
        );
      } else {
        msgs = await _chatService.getCircleMessages(
          circleId,
          page: 1,
          perPage: 30,
        );
      }
      msgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (msgs.isEmpty && state.messages.isEmpty) return;

      final updatedMessages = _mergeMessages(
        state.messages,
        msgs,
        isRefresh: true,
      );

      final hasChanged =
          updatedMessages.length != state.messages.length ||
          !_messageListsEqual(updatedMessages, state.messages);

      if (!hasChanged) return;

      emit(state.copyWith(messages: updatedMessages));
    } catch (_) {}
  }

  bool _messageListsEqual(List<ChatMessage> a, List<ChatMessage> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].content != b[i].content) {
        return false;
      }
    }
    return true;
  }

  Future<void> _onCircleLoadMoreMessages(
    CircleLoadMoreMessages event,
    Emitter<CircleChatState> emit,
  ) async {
    if (state.status != CircleChatStatus.loaded ||
        state.hasReachedMax ||
        state.isFetchingMore) {
      return;
    }

    emit(state.copyWith(isFetchingMore: true));
    try {
      final nextPage = state.currentPage + 1;
      final List<ChatMessage> msgs;
      if (state.isLeadership) {
        msgs = await _chatService.getCircleLeadershipMessages(
          circleId,
          page: nextPage,
          perPage: 30,
        );
      } else {
        msgs = await _chatService.getCircleMessages(
          circleId,
          page: nextPage,
          perPage: 30,
        );
      }

      if (msgs.isEmpty) {
        emit(state.copyWith(hasReachedMax: true, isFetchingMore: false));
      } else {
        msgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final updatedMessages = _mergeMessages(state.messages, msgs);
        emit(
          state.copyWith(
            messages: updatedMessages,
            currentPage: nextPage,
            isFetchingMore: false,
            hasReachedMax: msgs.length < 30,
          ),
        );
      }
    } catch (_) {
      emit(state.copyWith(isFetchingMore: false));
    }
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

  Future<void> _onCircleMessageSent(
    CircleMessageSent event,
    Emitter<CircleChatState> emit,
  ) async {
    final text = event.content.trim();
    final hasText = text.isNotEmpty;
    final hasFiles = state.selectedFiles.isNotEmpty;

    if (!hasText && !hasFiles) return;
    if (state.isSending) return;

    // We can use a temporary ID and senderId = 'me' or user token's id if available.
    // In our ChatRoomView, we determine isMine by comparing message.author.id to currentUserId.
    // So let's create a temp message.
    final tempMessage = ChatMessage(
      id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
      chatId: circleId,
      senderId: 'me', // Will map to flyer message author
      content: hasText ? text : (hasFiles ? '[Sending media...]' : ''),
      isRead: false,
      createdAt: DateTime.now(),
      sender: ChatUser(id: 'me', displayName: 'You'),
    );

    final filesToSend = List<File>.from(state.selectedFiles);

    emit(
      state.copyWith(
        isSending: true,
        messages: [tempMessage, ...state.messages],
        selectedFiles: const [],
      ),
    );

    try {
      final ChatMessage sent;
      if (hasFiles) {
        if (state.isLeadership) {
          sent = await _chatService.sendCircleLeadershipMessageWithAttachments(
            circleId,
            content: hasText ? text : null,
            files: filesToSend,
          );
        } else {
          sent = await _chatService.sendCircleMessageWithAttachments(
            circleId,
            content: hasText ? text : null,
            files: filesToSend,
          );
        }
      } else {
        if (state.isLeadership) {
          sent = await _chatService.sendCircleLeadershipMessage(circleId, text);
        } else {
          sent = await _chatService.sendCircleMessage(circleId, text);
        }
      }

      final updatedMessages = state.messages
          .map((m) => m.id == tempMessage.id ? sent : m)
          .toList();
      emit(state.copyWith(isSending: false, messages: updatedMessages));
    } catch (e) {
      final updatedMessages = state.messages
          .where((m) => m.id != tempMessage.id)
          .toList();
      emit(
        state.copyWith(
          isSending: false,
          messages: updatedMessages,
          selectedFiles: filesToSend, // restore files to let user retry
        ),
      );
    }
  }

  void _onCircleFilesPicked(
    CircleFilesPicked event,
    Emitter<CircleChatState> emit,
  ) {
    emit(
      state.copyWith(selectedFiles: [...state.selectedFiles, ...event.files]),
    );
  }

  void _onCircleFileRemoved(
    CircleFileRemoved event,
    Emitter<CircleChatState> emit,
  ) {
    final updated = List<File>.from(state.selectedFiles)..removeAt(event.index);
    emit(state.copyWith(selectedFiles: updated));
  }

  void _onCircleSelectionModeToggled(
    CircleSelectionModeToggled event,
    Emitter<CircleChatState> emit,
  ) {
    if (state.isSelectionMode) {
      emit(
        state.copyWith(isSelectionMode: false, selectedMessageIds: const {}),
      );
    } else {
      emit(
        state.copyWith(
          isSelectionMode: true,
          selectedMessageIds: event.messageId != null
              ? {event.messageId!}
              : const {},
        ),
      );
    }
  }

  void _onCircleMessageSelected(
    CircleMessageSelected event,
    Emitter<CircleChatState> emit,
  ) {
    final selected = Set<String>.from(state.selectedMessageIds);
    if (selected.contains(event.messageId)) {
      selected.remove(event.messageId);
      if (selected.isEmpty) {
        emit(
          state.copyWith(isSelectionMode: false, selectedMessageIds: const {}),
        );
      } else {
        emit(state.copyWith(selectedMessageIds: selected));
      }
    } else {
      selected.add(event.messageId);
      emit(state.copyWith(selectedMessageIds: selected));
    }
  }

  Future<void> _onCircleBulkDeleteMessages(
    CircleBulkDeleteMessages event,
    Emitter<CircleChatState> emit,
  ) async {
    final messagesToDelete = event.messages
        .where((m) => !m.id.startsWith('temp-'))
        .toList();
    if (messagesToDelete.isEmpty) {
      emit(
        state.copyWith(isSelectionMode: false, selectedMessageIds: const {}),
      );
      return;
    }

    final updatedMessages = state.messages
        .where((m) => !messagesToDelete.any((dm) => dm.id == m.id))
        .toList();
    emit(
      state.copyWith(
        isSelectionMode: false,
        selectedMessageIds: const {},
        messages: updatedMessages,
      ),
    );

    try {
      for (final msg in messagesToDelete) {
        if (state.isLeadership) {
          if (event.deleteForEveryone) {
            await _chatService.deleteCircleLeadershipMessageForEveryone(
              circleId,
              msg.id,
            );
          } else {
            await _chatService.deleteCircleLeadershipMessageForMe(
              circleId,
              msg.id,
            );
          }
        } else {
          if (event.deleteForEveryone) {
            await _chatService.deleteCircleMessage(circleId, msg.id);
          } else {
            await _chatService.deleteMessageForMe(msg.id);
          }
        }
      }
    } catch (e) {
      debugPrint('[CircleChatBloc] Error deleting messages: $e');
    }
  }

  Future<void> _onCircleVoiceRecordingStarted(
    CircleVoiceRecordingStarted event,
    Emitter<CircleChatState> emit,
  ) async {
    try {
      await _voiceRecordingService.startRecording();
      emit(state.copyWith(isRecordingVoice: true, recordingDurationSeconds: 0));
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!isClosed) {
          add(CircleRecordingTimerUpdated(timer.tick));
        }
      });
    } catch (_) {}
  }

  Future<void> _onCircleVoiceRecordingStopped(
    CircleVoiceRecordingStopped event,
    Emitter<CircleChatState> emit,
  ) async {
    _recordingTimer?.cancel();
    final file = await _voiceRecordingService.stopRecording();
    if (file != null) {
      emit(
        state.copyWith(
          isRecordingVoice: false,
          recordingDurationSeconds: 0,
          selectedFiles: [...state.selectedFiles, file],
        ),
      );
      add(const CircleMessageSent(''));
    } else {
      emit(
        state.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0),
      );
    }
  }

  Future<void> _onCircleVoiceRecordingCancelled(
    CircleVoiceRecordingCancelled event,
    Emitter<CircleChatState> emit,
  ) async {
    _recordingTimer?.cancel();
    await _voiceRecordingService.cancelRecording();
    emit(state.copyWith(isRecordingVoice: false, recordingDurationSeconds: 0));
  }

  void _onCircleRecordingTimerUpdated(
    CircleRecordingTimerUpdated event,
    Emitter<CircleChatState> emit,
  ) {
    emit(state.copyWith(recordingDurationSeconds: event.duration));
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    _recordingTimer?.cancel();
    return super.close();
  }
}
