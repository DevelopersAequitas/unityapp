import '../repositories/discussion_session_repository.dart';

class MinimizeDiscussionUseCase {
  const MinimizeDiscussionUseCase(this._repository);
  final DiscussionSessionRepository _repository;

  void call() => _repository.minimize();
}
