import '../entities/discussion_chat_entity.dart';
import '../repositories/discussion_chat_repository.dart';

class GetChatMessagesUseCase {
  const GetChatMessagesUseCase(this._repository);
  final DiscussionChatRepository _repository;

  Future<ChatPageEntity> call(int page) => _repository.getPage(page);
}
