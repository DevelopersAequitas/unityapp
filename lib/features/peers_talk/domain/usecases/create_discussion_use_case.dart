import '../entities/discussion_draft_entity.dart';
import '../repositories/discussion_rooms_repository.dart';

class CreateDiscussionUseCase {
  const CreateDiscussionUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<String> call(DiscussionDraftEntity draft) => _repository.create(draft);
}
