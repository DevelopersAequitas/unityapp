import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class LeadershipChatEvent extends Equatable {
  const LeadershipChatEvent();
  @override
  List<Object?> get props => [];
}

class LoadLeadershipMessagesEvent extends LeadershipChatEvent {
  final String circleId;
  final int page;
  const LoadLeadershipMessagesEvent({required this.circleId, this.page = 1});
  @override
  List<Object?> get props => [circleId, page];
}

class LoadMoreLeadershipMessagesEvent extends LeadershipChatEvent {
  final String circleId;
  const LoadMoreLeadershipMessagesEvent({required this.circleId});
  @override
  List<Object?> get props => [circleId];
}


class SendLeadershipMessageEvent extends LeadershipChatEvent {
  final String circleId;
  final String text;
  final List<File>? files;
  const SendLeadershipMessageEvent({required this.circleId, required this.text, this.files});
  @override
  List<Object?> get props => [circleId, text, files];
}

class PollLeadershipMessagesEvent extends LeadershipChatEvent {
  final String circleId;
  const PollLeadershipMessagesEvent({required this.circleId});
  @override
  List<Object?> get props => [circleId];
}

class LeadershipSelectionModeToggled extends LeadershipChatEvent {
  final String? messageId;
  const LeadershipSelectionModeToggled([this.messageId]);
  @override
  List<Object?> get props => [messageId];
}

class LeadershipMessageSelected extends LeadershipChatEvent {
  final String messageId;
  const LeadershipMessageSelected(this.messageId);
  @override
  List<Object?> get props => [messageId];
}

class DeleteLeadershipMessagesEvent extends LeadershipChatEvent {
  final List<String> messageIds;
  final bool forEveryone;
  const DeleteLeadershipMessagesEvent(this.messageIds, {this.forEveryone = false});
  @override
  List<Object?> get props => [messageIds, forEveryone];
}

class LeadershipFilesPickedEvent extends LeadershipChatEvent {
  final List<File> files;
  const LeadershipFilesPickedEvent(this.files);
  @override
  List<Object?> get props => [files];
}

class LeadershipFileRemovedEvent extends LeadershipChatEvent {
  final int index;
  const LeadershipFileRemovedEvent(this.index);
  @override
  List<Object?> get props => [index];
}

class LeadershipVoiceRecordingStartedEvent extends LeadershipChatEvent {
  const LeadershipVoiceRecordingStartedEvent();
}

class LeadershipVoiceRecordingStoppedEvent extends LeadershipChatEvent {
  const LeadershipVoiceRecordingStoppedEvent();
}

class LeadershipVoiceRecordingCancelledEvent extends LeadershipChatEvent {
  const LeadershipVoiceRecordingCancelledEvent();
}

class LeadershipVoiceRecordingDurationUpdatedEvent extends LeadershipChatEvent {
  final int duration;
  const LeadershipVoiceRecordingDurationUpdatedEvent(this.duration);
  @override
  List<Object?> get props => [duration];
}

class MarkLeadershipMessagesReadEvent extends LeadershipChatEvent {
  final String circleId;
  const MarkLeadershipMessagesReadEvent({required this.circleId});
  @override
  List<Object?> get props => [circleId];
}
