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
  final List<File> selectedFiles;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;

  const CircleChatLoaded({
    required this.circleId,
    required this.messages,
    this.isSending = false,
    this.error,
    this.selectedFiles = const [],
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
  });

  CircleChatLoaded copyWith({
    String? circleId,
    List<CircleChatMessage>? messages,
    bool? isSending,
    String? error,
    List<File>? selectedFiles,
    bool? isSelectionMode,
    Set<String>? selectedMessageIds,
  }) {
    return CircleChatLoaded(
      circleId: circleId ?? this.circleId,
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      error: error,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedMessageIds: selectedMessageIds ?? this.selectedMessageIds,
    );
  }

  @override
  List<Object?> get props => [
        circleId,
        messages,
        isSending,
        error,
        selectedFiles,
        isSelectionMode,
        selectedMessageIds,
      ];
}

class CircleChatError extends CircleChatState {
  final String message;

  const CircleChatError(this.message);

  @override
  List<Object?> get props => [message];
}
