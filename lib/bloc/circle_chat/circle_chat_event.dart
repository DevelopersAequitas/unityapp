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
