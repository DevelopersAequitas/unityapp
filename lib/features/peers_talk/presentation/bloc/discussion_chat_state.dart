import 'package:equatable/equatable.dart';
import '../../domain/entities/discussion_chat_entity.dart';

enum DiscussionChatStatus { initial, loading, success, error }

class DiscussionChatState extends Equatable {
  const DiscussionChatState({
    this.status = DiscussionChatStatus.initial,
    this.access = const ChatAccessEntity(),
    this.pages = const {},
    this.lastPage = 1,
    this.loadCount = 0,
    this.isSending = false,
    this.isPinning = false,
    this.error = '',
    this.outcome,
  });

  final DiscussionChatStatus status;
  final ChatAccessEntity access;
  final Map<int, List<ChatMessageEntity>> pages;

  /// [loadCount] grows after every load, even when nothing changed.
  final int lastPage, loadCount;
  final bool isSending, isPinning;
  final String error;
  final DiscussionChatOutcome? outcome;

  bool get isLoading =>
      status == DiscussionChatStatus.initial ||
      status == DiscussionChatStatus.loading;
  bool get hasMore => pages.length < lastPage;

  /// Pages can overlap when new messages arrive between loads.
  List<ChatMessageEntity> get messages {
    final seen = <String>{};
    return [
      for (final page in pages.values)
        for (final message in page)
          if (message.id == null || seen.add(message.id!)) message,
    ];
  }

  DiscussionChatState copyWith({
    DiscussionChatStatus? status,
    ChatAccessEntity? access,
    Map<int, List<ChatMessageEntity>>? pages,
    int? lastPage,
    int? loadCount,
    bool? isSending,
    bool? isPinning,
    String? error,
    DiscussionChatOutcome? outcome,
  }) => DiscussionChatState(
    status: status ?? this.status,
    access: access ?? this.access,
    pages: pages ?? this.pages,
    lastPage: lastPage ?? this.lastPage,
    loadCount: loadCount ?? this.loadCount,
    isSending: isSending ?? this.isSending,
    isPinning: isPinning ?? this.isPinning,
    error: error ?? this.error,
    outcome: outcome,
  );

  @override
  List<Object?> get props => [
    status,
    access,
    pages,
    lastPage,
    loadCount,
    isSending,
    isPinning,
    error,
    outcome,
  ];
}

/// Something the screen should do once.
sealed class DiscussionChatOutcome extends Equatable {
  const DiscussionChatOutcome();
  @override
  List<Object?> get props => [];
}

final class ChatMessageAccepted extends DiscussionChatOutcome {
  const ChatMessageAccepted();
}

final class ChatListUpdated extends DiscussionChatOutcome {
  const ChatListUpdated();
}

final class ChatProblem extends DiscussionChatOutcome {
  const ChatProblem(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
