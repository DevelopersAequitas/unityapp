import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:unity/models/chat_models.dart';

enum CircleChatStatus { initial, loading, loaded, error }

class CircleChatState extends Equatable {
  final CircleChatStatus status;
  final List<ChatMessage> messages;
  final String? error;
  final bool isSending;
  final List<File> selectedFiles;
  final bool isRecordingVoice;
  final int recordingDurationSeconds;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;
  final int currentPage;
  final bool hasReachedMax;
  final bool isFetchingMore;
  final bool isLeadership;

  const CircleChatState({
    this.status = CircleChatStatus.initial,
    this.messages = const [],
    this.error,
    this.isSending = false,
    this.selectedFiles = const [],
    this.isRecordingVoice = false,
    this.recordingDurationSeconds = 0,
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
    this.isLeadership = false,
  });

  CircleChatState copyWith({
    CircleChatStatus? status,
    List<ChatMessage>? messages,
    String? error,
    bool? isSending,
    List<File>? selectedFiles,
    bool? isRecordingVoice,
    int? recordingDurationSeconds,
    bool? isSelectionMode,
    Set<String>? selectedMessageIds,
    int? currentPage,
    bool? hasReachedMax,
    bool? isFetchingMore,
    bool? isLeadership,
  }) {
    return CircleChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      error: error ?? this.error,
      isSending: isSending ?? this.isSending,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      isRecordingVoice: isRecordingVoice ?? this.isRecordingVoice,
      recordingDurationSeconds:
          recordingDurationSeconds ?? this.recordingDurationSeconds,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedMessageIds: selectedMessageIds ?? this.selectedMessageIds,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
      isLeadership: isLeadership ?? this.isLeadership,
    );
  }

  @override
  List<Object?> get props => [
        status,
        messages,
        error,
        isSending,
        selectedFiles,
        isRecordingVoice,
        recordingDurationSeconds,
        isSelectionMode,
        selectedMessageIds,
        currentPage,
        hasReachedMax,
        isFetchingMore,
        isLeadership,
      ];
}
