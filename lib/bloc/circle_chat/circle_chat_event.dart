import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:unity/models/chat_models.dart';

abstract class CircleChatEvent extends Equatable {
  const CircleChatEvent();

  @override
  List<Object?> get props => [];
}

class CircleChatStarted extends CircleChatEvent {
  final String circleId;
  const CircleChatStarted(this.circleId);

  @override
  List<Object?> get props => [circleId];
}

class CircleMessagesRefreshed extends CircleChatEvent {
  const CircleMessagesRefreshed();
}

class CircleLoadMoreMessages extends CircleChatEvent {}

class CircleMessageSent extends CircleChatEvent {
  final String content;
  const CircleMessageSent(this.content);

  @override
  List<Object?> get props => [content];
}

class CircleFilesPicked extends CircleChatEvent {
  final List<File> files;
  const CircleFilesPicked(this.files);

  @override
  List<Object?> get props => [files];
}

class CircleFileRemoved extends CircleChatEvent {
  final int index;
  const CircleFileRemoved(this.index);

  @override
  List<Object?> get props => [index];
}

class CircleSelectionModeToggled extends CircleChatEvent {
  final String? messageId;
  const CircleSelectionModeToggled([this.messageId]);

  @override
  List<Object?> get props => [messageId];
}

class CircleMessageSelected extends CircleChatEvent {
  final String messageId;
  const CircleMessageSelected(this.messageId);

  @override
  List<Object?> get props => [messageId];
}

class CircleBulkDeleteMessages extends CircleChatEvent {
  final List<ChatMessage> messages;
  final bool deleteForEveryone;
  const CircleBulkDeleteMessages(this.messages, this.deleteForEveryone);

  @override
  List<Object?> get props => [messages, deleteForEveryone];
}

class CircleVoiceRecordingStarted extends CircleChatEvent {
  const CircleVoiceRecordingStarted();
}

class CircleVoiceRecordingStopped extends CircleChatEvent {
  const CircleVoiceRecordingStopped();
}

class CircleVoiceRecordingCancelled extends CircleChatEvent {
  const CircleVoiceRecordingCancelled();
}

class CircleRecordingTimerUpdated extends CircleChatEvent {
  final int duration;
  const CircleRecordingTimerUpdated(this.duration);

  @override
  List<Object?> get props => [duration];
}

class CircleChatModeChanged extends CircleChatEvent {
  final bool isLeadership;
  const CircleChatModeChanged(this.isLeadership);

  @override
  List<Object?> get props => [isLeadership];
}
