import 'package:equatable/equatable.dart';

class ChatMessageEntity extends Equatable {
  const ChatMessageEntity({
    required this.author,
    required this.text,
    this.id,
    this.photoUrl,
    this.isPinned = false,
    this.reactions = const {},
    this.myReactions = const {},
  });
  final String? id;
  final String author, text;
  final String? photoUrl;
  final bool isPinned;

  /// How many Peers used each emoji.
  final Map<String, int> reactions;
  final Set<String> myReactions;

  @override
  List<Object?> get props => [
    id,
    author,
    text,
    photoUrl,
    isPinned,
    reactions,
    myReactions,
  ];
}

class ChatPageEntity extends Equatable {
  const ChatPageEntity({required this.messages, required this.lastPage});
  final List<ChatMessageEntity> messages;
  final int lastPage;
  @override
  List<Object?> get props => [messages, lastPage];
}

class ChatAccessEntity extends Equatable {
  const ChatAccessEntity({
    this.isAvailable = true,
    this.canPin = false,
    this.revision = -1,
    this.latest = const [],
  });
  final bool isAvailable, canPin;

  /// Changes when there is something new to load.
  final int revision;

  /// The newest messages, as they arrive.
  final List<ChatMessageEntity> latest;
  @override
  List<Object?> get props => [isAvailable, canPin, revision, latest];
}
