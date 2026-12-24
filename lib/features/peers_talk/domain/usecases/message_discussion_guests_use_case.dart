import '../repositories/discussion_session_repository.dart';

class MessageDiscussionGuestsUseCase {
  const MessageDiscussionGuestsUseCase(this._repository);
  final DiscussionSessionRepository _repository;

  Future<int> call(
    String roomId, {
    required bool live,
    required Set<String> guestIds,
  }) => _repository.messageGuests(roomId, live: live, guestIds: guestIds);
}
