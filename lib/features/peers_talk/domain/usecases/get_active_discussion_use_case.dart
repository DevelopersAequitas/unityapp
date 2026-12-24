import '../entities/discussion_session_entity.dart';
import '../repositories/discussion_session_repository.dart';

class GetActiveDiscussionUseCase {
  const GetActiveDiscussionUseCase(this._repository);
  final DiscussionSessionRepository _repository;

  ActiveDiscussionEntity call() => _repository.active;
}
