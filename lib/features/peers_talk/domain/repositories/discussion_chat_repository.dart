import '../entities/discussion_chat_entity.dart';

/// Chat of the live discussion.
abstract class DiscussionChatRepository {
  Stream<ChatAccessEntity> watchAccess();
  Future<ChatPageEntity> getPage(int page);
  Future<void> send(String text, {required bool pinned});
  Future<void> react(String messageId, String emoji);
}
