import '../repositories/discussion_session_repository.dart';

class EnterDiscussionUseCase {
  const EnterDiscussionUseCase(this._repository);
  final DiscussionSessionRepository _repository;

  Future<void> call(String roomId, {required bool start}) =>
      _repository.enter(roomId, start: start);
}
