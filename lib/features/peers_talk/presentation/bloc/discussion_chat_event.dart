import 'package:equatable/equatable.dart';

sealed class DiscussionChatEvent extends Equatable {
  const DiscussionChatEvent();
  @override
  List<Object?> get props => [];
}

final class ChatStarted extends DiscussionChatEvent {
  const ChatStarted();
}

final class ChatPageRequested extends DiscussionChatEvent {
  const ChatPageRequested([this.page = 1]);
  final int page;
  @override
  List<Object?> get props => [page];
}

final class ChatPinToggled extends DiscussionChatEvent {
  const ChatPinToggled();
}

final class ChatMessageSubmitted extends DiscussionChatEvent {
  const ChatMessageSubmitted(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

final class ChatReactionToggled extends DiscussionChatEvent {
  const ChatReactionToggled(this.messageId, this.emoji);
  final String messageId, emoji;
  @override
  List<Object?> get props => [messageId, emoji];
}
