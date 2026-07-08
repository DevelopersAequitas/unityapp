import 'package:equatable/equatable.dart';

abstract class CircleChatEvent extends Equatable {
  const CircleChatEvent();

  @override
  List<Object?> get props => [];
}

class LoadCircleMessagesEvent extends CircleChatEvent {
  final String circleId;
  const LoadCircleMessagesEvent({required this.circleId});

  @override
  List<Object?> get props => [circleId];
}

class SendCircleMessageEvent extends CircleChatEvent {
  final String circleId;
  final String messageText;
  const SendCircleMessageEvent({required this.circleId, required this.messageText});

  @override
  List<Object?> get props => [circleId, messageText];
}

class PollCircleMessagesEvent extends CircleChatEvent {
  final String circleId;
  const PollCircleMessagesEvent({required this.circleId});

  @override
  List<Object?> get props => [circleId];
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
  const DeleteCircleMessagesEvent(this.messageIds, {required this.forEveryone});

  @override
  List<Object?> get props => [messageIds, forEveryone];
}
