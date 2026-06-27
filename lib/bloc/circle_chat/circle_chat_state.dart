import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:unity/models/circle_chat_models.dart';

abstract class CircleChatState extends Equatable {
  const CircleChatState();

  @override
  List<Object?> get props => [];
}

class CircleChatInitial extends CircleChatState {}

class CircleChatLoading extends CircleChatState {}

class CircleChatLoaded extends CircleChatState {
  final String circleId;
  final List<CircleChatMessage> messages;
  final bool isSending;
  final String? error;
  final bool isRecordingVoice;
  final int recordingDurationSeconds;
  final List<File> selectedFiles;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;
  final int currentPage;
  final bool hasReachedMax;
  final bool isFetchingMore;

  const CircleChatLoaded({
    required this.circleId,
    required this.messages,
    this.isSending = false,
    this.error,
    this.isRecordingVoice = false,
    this.recordingDurationSeconds = 0,
    this.selectedFiles = const [],
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
  });

  CircleChatLoaded copyWith({
    String? circleId,
    List<CircleChatMessage>? messages,
    bool? isSending,
    String? error,
    bool? isRecordingVoice,
    int? recordingDurationSeconds,
    List<File>? selectedFiles,
    bool? isSelectionMode,
    Set<String>? selectedMessageIds,
    int? currentPage,
    bool? hasReachedMax,
    bool? isFetchingMore,
  }) {
    return CircleChatLoaded(
      circleId: circleId ?? this.circleId,
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      error: error,
      isRecordingVoice: isRecordingVoice ?? this.isRecordingVoice,
      recordingDurationSeconds: recordingDurationSeconds ?? this.recordingDurationSeconds,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedMessageIds: selectedMessageIds ?? this.selectedMessageIds,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }

  @override
  List<Object?> get props => [
        circleId,
        messages,
        isSending,
        error,
        isRecordingVoice,
        recordingDurationSeconds,
        selectedFiles,
        isSelectionMode,
        selectedMessageIds,
        currentPage,
        hasReachedMax,
        isFetchingMore,
      ];
}

class CircleChatError extends CircleChatState {
  final String message;

  const CircleChatError(this.message);

  @override
  List<Object?> get props => [message];
}
