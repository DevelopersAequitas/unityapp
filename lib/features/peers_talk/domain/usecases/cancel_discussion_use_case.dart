import '../repositories/discussion_rooms_repository.dart';

class CancelDiscussionUseCase {
  const CancelDiscussionUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<void> call(String id) => _repository.cancel(id);
}
