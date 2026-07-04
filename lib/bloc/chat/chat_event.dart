import 'package:equatable/equatable.dart';
import 'package:unity/models/chat_models.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

class ChatStarted extends ChatEvent {
  final String chatId;
  const ChatStarted(this.chatId);

  @override
  List<Object?> get props => [chatId];
}

class MessageSent extends ChatEvent {
  final String content;
  const MessageSent(this.content);

  @override
  List<Object?> get props => [content];
}

class TypingStatusChanged extends ChatEvent {
  final bool isTyping;
  const TypingStatusChanged(this.isTyping);

  @override
  List<Object?> get props => [isTyping];
}

class SelectionModeToggled extends ChatEvent {
  final String? messageId;
  const SelectionModeToggled([this.messageId]);

  @override
  List<Object?> get props => [messageId];
}

class MessageSelected extends ChatEvent {
  final String messageId;
  const MessageSelected(this.messageId);

  @override
  List<Object?> get props => [messageId];
}

class BulkDeleteMessages extends ChatEvent {
  final List<ChatMessage> messages;
  final bool forEveryone;
  const BulkDeleteMessages(this.messages, this.forEveryone);

  @override
  List<Object?> get props => [messages, forEveryone];
}

class PeerUnblocked extends ChatEvent {
  const PeerUnblocked();
}

class TypingStatusReceived extends ChatEvent {
  final String userId;
  final bool isTyping;
  const TypingStatusReceived({required this.userId, required this.isTyping});

  @override
  List<Object?> get props => [userId, isTyping];
}

class MessageReceived extends ChatEvent {
  final ChatMessage message;
  const MessageReceived(this.message);

  @override
  List<Object?> get props => [message];
}

class PollMessagesEvent extends ChatEvent {
  const PollMessagesEvent();
}
