import '../../domain/entities/discussion_chat_entity.dart';
import '../../talk_api.dart';

class ChatPageModel {
  const ChatPageModel({required this.messages, required this.lastPage});
  final List<ChatMessageModel> messages;
  final int lastPage;

  factory ChatPageModel.fromJson(Json json) => ChatPageModel(
    messages: responseItems(
      json,
      'messages',
    ).map(ChatMessageModel.new).toList(growable: false),
    lastPage: responseLastPage(json, 'messages'),
  );

  ChatPageEntity toEntity() => ChatPageEntity(
    messages: messages
        .map((message) => message.toEntity())
        .toList(growable: false),
    lastPage: lastPage,
  );
}

class ChatMessageModel {
  const ChatMessageModel(this._json);
  final Json _json;

  ChatMessageEntity toEntity() {
    final user = _json['user'] ?? _json['sender'];
    final mine = _json['my_reactions'];
    return ChatMessageEntity(
      id: _json['id']?.toString(),
      author:
          (user is Json ? user['display_name'] ?? user['name'] : null)
              ?.toString() ??
          'Peer',
      text: _json['content']?.toString() ?? '',
      photoUrl: user is Json ? user['profile_photo_url']?.toString() : null,
      isPinned: _json['is_pinned'] == true,
      reactions: _reactions(_json['reactions']),
      myReactions: mine is List ? mine.whereType<String>().toSet() : const {},
    );
  }

  /// The server sends either {emoji: count} or a list of both.
  static Map<String, int> _reactions(dynamic value) {
    int count(dynamic number) => int.tryParse('$number') ?? 0;
    if (value is Json) {
      return value.map((emoji, number) => MapEntry(emoji, count(number)));
    }
    return {
      for (final item in rows(value)) '${item['emoji']}': count(item['count']),
    };
  }
}
