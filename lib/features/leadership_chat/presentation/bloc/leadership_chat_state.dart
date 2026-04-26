import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';

abstract class LeadershipChatState extends Equatable {
  const LeadershipChatState();
  @override
  List<Object?> get props => [];
}

class LeadershipChatInitial extends LeadershipChatState {}

class LeadershipChatLoading extends LeadershipChatState {}

class LeadershipChatLoaded extends LeadershipChatState {
  final String circleId;
  final List<LeadershipMessage> messages;
  final bool isSending;
  final String? error;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;
  final bool isLeadershipMember;
  final bool canSendMessage;
  final int currentPage;
  final bool hasReachedMax;
  final bool isFetchingMore;

  // Multimedia states
  final List<File> selectedFiles;
  final bool isRecordingVoice;
  final int recordingDurationSeconds;

  const LeadershipChatLoaded({
    required this.circleId,
    required this.messages,
    this.isSending = false,
    this.error,
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
    this.isLeadershipMember = false,
    this.canSendMessage = false,
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
    this.selectedFiles = const [],
    this.isRecordingVoice = false,
    this.recordingDurationSeconds = 0,
  });

  LeadershipChatLoaded copyWith({
    List<LeadershipMessage>? messages,
    bool? isSending,
    String? error,
    bool? isSelectionMode,
    Set<String>? selectedMessageIds,
    bool? isLeadershipMember,
    bool? canSendMessage,
    int? currentPage,
    bool? hasReachedMax,
    bool? isFetchingMore,
    List<File>? selectedFiles,
    bool? isRecordingVoice,
    int? recordingDurationSeconds,
  }) {
    return LeadershipChatLoaded(
      circleId: circleId,
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      error: error,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedMessageIds: selectedMessageIds ?? this.selectedMessageIds,
      isLeadershipMember: isLeadershipMember ?? this.isLeadershipMember,
      canSendMessage: canSendMessage ?? this.canSendMessage,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      isRecordingVoice: isRecordingVoice ?? this.isRecordingVoice,
      recordingDurationSeconds: recordingDurationSeconds ?? this.recordingDurationSeconds,
    );
  }

  @override
  List<Object?> get props => [
        circleId,
        messages,
        isSending,
        error,
        isSelectionMode,
        selectedMessageIds,
        isLeadershipMember,
        canSendMessage,
        currentPage,
        hasReachedMax,
        isFetchingMore,
        selectedFiles,
        isRecordingVoice,
        recordingDurationSeconds,
      ];
}


class LeadershipChatError extends LeadershipChatState {
  final String message;
  const LeadershipChatError(this.message);
  @override
  List<Object?> get props => [message];
}

class LeadershipChatNotAuthorized extends LeadershipChatState {}
