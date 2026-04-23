import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class CircleChatEvent extends Equatable {
  const CircleChatEvent();

  @override
  List<Object?> get props => [];
}

class LoadCircleMessagesEvent extends CircleChatEvent {
  final String circleId;
  final int page;

  const LoadCircleMessagesEvent({required this.circleId, this.page = 1});

  @override
  List<Object?> get props => [circleId, page];
}

class LoadMoreCircleMessagesEvent extends CircleChatEvent {
  final String circleId;
  const LoadMoreCircleMessagesEvent({required this.circleId});

  @override
  List<Object?> get props => [circleId];
}


class SendCircleMessageEvent extends CircleChatEvent {
  final String circleId;
  final String text;

  const SendCircleMessageEvent({required this.circleId, required this.text});

  @override
  List<Object?> get props => [circleId, text];
}

class PollCircleMessagesEvent extends CircleChatEvent {
  final String circleId;

  const PollCircleMessagesEvent({required this.circleId});

  @override
  List<Object?> get props => [circleId];
}

class FilesPickedEvent extends CircleChatEvent {
  final List<File> files;
  const FilesPickedEvent(this.files);

  @override
  List<Object?> get props => [files];
}

class FileRemovedEvent extends CircleChatEvent {
  final int index;
  const FileRemovedEvent(this.index);

  @override
  List<Object?> get props => [index];
}

class VoiceRecordingStartedEvent extends CircleChatEvent {
  const VoiceRecordingStartedEvent();
}

class VoiceRecordingStoppedEvent extends CircleChatEvent {
  const VoiceRecordingStoppedEvent();
}

class VoiceRecordingCancelledEvent extends CircleChatEvent {
  const VoiceRecordingCancelledEvent();
}

class RecordingTimerUpdatedEvent extends CircleChatEvent {
  final int duration;
  const RecordingTimerUpdatedEvent(this.duration);

  @override
  List<Object?> get props => [duration];
}

class CircleChatSelectionModeToggled extends CircleChatEvent {
  final String? messageId;
  const CircleChatSelectionModeToggled([this.messageId]);

  @override
  List<Object?> get props => [messageId];
}

class CircleChatMessageSelected extends CircleChatEvent {
  final String messageId;
  const CircleChatMessageSelected(this.messageId);

  @override
  List<Object?> get props => [messageId];
}

class DeleteCircleMessagesEvent extends CircleChatEvent {
  final List<String> messageIds;
  final bool forEveryone;
  const DeleteCircleMessagesEvent(this.messageIds, {this.forEveryone = false});

  @override
  List<Object?> get props => [messageIds, forEveryone];
}
