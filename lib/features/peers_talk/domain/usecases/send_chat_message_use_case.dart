import '../repositories/discussion_chat_repository.dart';

class SendChatMessageUseCase {
  const SendChatMessageUseCase(this._repository);
  final DiscussionChatRepository _repository;

  Future<void> call(String text, {required bool pinned}) =>
      _repository.send(text, pinned: pinned);
}
