import '../entities/discussion_chat_entity.dart';
import '../repositories/discussion_chat_repository.dart';

class WatchChatAccessUseCase {
  const WatchChatAccessUseCase(this._repository);
  final DiscussionChatRepository _repository;

  Stream<ChatAccessEntity> call() => _repository.watchAccess();
}
