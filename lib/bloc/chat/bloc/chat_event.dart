import 'dart:io';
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

class MessagesRefreshed extends ChatEvent {
  const MessagesRefreshed();
}

class LoadMoreMessages extends ChatEvent {}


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

class OtherTypingStatusChanged extends ChatEvent {
  final bool isTyping;
  const OtherTypingStatusChanged(this.isTyping);

  @override
  List<Object?> get props => [isTyping];
}

class FilesPicked extends ChatEvent {
  final List<File> files;
  const FilesPicked(this.files);

  @override
  List<Object?> get props => [files];
}

class FileRemoved extends ChatEvent {
  final int index;
  const FileRemoved(this.index);

  @override
  List<Object?> get props => [index];
}

class EmojiPickerToggled extends ChatEvent {
  const EmojiPickerToggled();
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
  final bool deleteForEveryone;
  const BulkDeleteMessages(this.messages, this.deleteForEveryone);

  @override
  List<Object?> get props => [messages, deleteForEveryone];
}

class VoiceRecordingStarted extends ChatEvent {
  const VoiceRecordingStarted();
}

class VoiceRecordingStopped extends ChatEvent {
  const VoiceRecordingStopped();
}

class VoiceRecordingCancelled extends ChatEvent {
  const VoiceRecordingCancelled();
}

class RecordingTimerUpdated extends ChatEvent {
  final int duration;
  const RecordingTimerUpdated(this.duration);

  @override
  List<Object?> get props => [duration];
}

class BlockStatusRefreshed extends ChatEvent {
  final bool isBlockedByMe;
  final bool hasBlockedMe;
  const BlockStatusRefreshed({required this.isBlockedByMe, required this.hasBlockedMe});

  @override
  List<Object?> get props => [isBlockedByMe, hasBlockedMe];
}

class PeerUnblocked extends ChatEvent {
  const PeerUnblocked();
}
