import '../repositories/discussion_chat_repository.dart';

class ReactToChatMessageUseCase {
  const ReactToChatMessageUseCase(this._repository);
  final DiscussionChatRepository _repository;

  Future<void> call(String messageId, String emoji) =>
      _repository.react(messageId, emoji);
}
