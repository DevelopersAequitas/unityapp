import '../entities/discussion_draft_entity.dart';
import '../entities/discussion_room_entity.dart';
import '../repositories/discussion_rooms_repository.dart';

class UpdateDiscussionUseCase {
  const UpdateDiscussionUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<void> call(DiscussionRoomEntity room, DiscussionDraftEntity draft) =>
      _repository.update(room, draft);
}
