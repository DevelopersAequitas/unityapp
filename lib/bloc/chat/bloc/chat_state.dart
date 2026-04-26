import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:unity/models/chat_models.dart';

enum ChatStatus { initial, loading, loaded, error }

class ChatState extends Equatable {
  final ChatStatus status;
  final List<ChatMessage> messages;
  final String? error;
  final bool isSending;
  final bool otherIsTyping;
  final int unreadFromOtherCount;
  final String? firstUnreadMessageId;
  final List<File> selectedFiles;
  final bool isRecordingVoice;
  final int recordingDurationSeconds;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;
  final bool isEmojiPickerVisible;
  final bool isTyping;
  final bool isBlockedByMe;
  final bool hasBlockedMe;
  final int currentPage;
  final bool hasReachedMax;
  final bool isFetchingMore;

  const ChatState({
    this.status = ChatStatus.initial,
    this.messages = const [],
    this.error,
    this.isSending = false,
    this.otherIsTyping = false,
    this.unreadFromOtherCount = 0,
    this.firstUnreadMessageId,
    this.selectedFiles = const [],
    this.isRecordingVoice = false,
    this.recordingDurationSeconds = 0,
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
    this.isEmojiPickerVisible = false,
    this.isTyping = false,
    this.isBlockedByMe = false,
    this.hasBlockedMe = false,
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
  });

  ChatState copyWith({
    ChatStatus? status,
    List<ChatMessage>? messages,
    String? error,
    bool? isSending,
    bool? otherIsTyping,
    int? unreadFromOtherCount,
    String? firstUnreadMessageId,
    List<File>? selectedFiles,
    bool? isRecordingVoice,
    int? recordingDurationSeconds,
    bool? isSelectionMode,
    Set<String>? selectedMessageIds,
    bool? isEmojiPickerVisible,
    bool? isTyping,
    bool? isBlockedByMe,
    bool? hasBlockedMe,
    int? currentPage,
    bool? hasReachedMax,
    bool? isFetchingMore,
  }) {
    return ChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      error: error ?? this.error,
      isSending: isSending ?? this.isSending,
      otherIsTyping: otherIsTyping ?? this.otherIsTyping,
      unreadFromOtherCount: unreadFromOtherCount ?? this.unreadFromOtherCount,
      firstUnreadMessageId: firstUnreadMessageId ?? this.firstUnreadMessageId,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      isRecordingVoice: isRecordingVoice ?? this.isRecordingVoice,
      recordingDurationSeconds: recordingDurationSeconds ?? this.recordingDurationSeconds,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedMessageIds: selectedMessageIds ?? this.selectedMessageIds,
      isEmojiPickerVisible: isEmojiPickerVisible ?? this.isEmojiPickerVisible,
      isTyping: isTyping ?? this.isTyping,
      isBlockedByMe: isBlockedByMe ?? this.isBlockedByMe,
      hasBlockedMe: hasBlockedMe ?? this.hasBlockedMe,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }

  @override
  List<Object?> get props => [
        status,
        messages,
        error,
        isSending,
        otherIsTyping,
        unreadFromOtherCount,
        firstUnreadMessageId,
        selectedFiles,
        isRecordingVoice,
        recordingDurationSeconds,
        isSelectionMode,
        selectedMessageIds,
        isEmojiPickerVisible,
        isTyping,
        isBlockedByMe,
        hasBlockedMe,
        currentPage,
        hasReachedMax,
        isFetchingMore,
      ];
}

