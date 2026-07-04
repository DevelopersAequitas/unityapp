import 'package:equatable/equatable.dart';
import 'package:unity/models/chat_models.dart';

enum ChatStatus { initial, loading, loaded, error }

class ChatState extends Equatable {
  final ChatStatus status;
  final List<ChatMessage> messages;
  final String? error;
  final bool isSending;
  final bool otherIsTyping;
  final int unreadFromOtherCount;
  final String? firstUnreadMessageId;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;

  const ChatState({
    this.status = ChatStatus.initial,
    this.messages = const [],
    this.error,
    this.isSending = false,
    this.otherIsTyping = false,
    this.unreadFromOtherCount = 0,
    this.firstUnreadMessageId,
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
  });

  ChatState copyWith({
    ChatStatus? status,
    List<ChatMessage>? messages,
    String? error,
    bool? isSending,
    bool? otherIsTyping,
    int? unreadFromOtherCount,
    String? firstUnreadMessageId,
    bool? isSelectionMode,
    Set<String>? selectedMessageIds,
  }) {
    return ChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      error: error,
      isSending: isSending ?? this.isSending,
      otherIsTyping: otherIsTyping ?? this.otherIsTyping,
      unreadFromOtherCount: unreadFromOtherCount ?? this.unreadFromOtherCount,
      firstUnreadMessageId: firstUnreadMessageId ?? this.firstUnreadMessageId,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedMessageIds: selectedMessageIds ?? this.selectedMessageIds,
    );
  }

  @override
  List<Object?> get props => [
        status,
        messages,
        error,
        isSending,
        otherIsTyping,
        unreadFromOtherCount,
        firstUnreadMessageId,
        isSelectionMode,
        selectedMessageIds,
      ];
}
