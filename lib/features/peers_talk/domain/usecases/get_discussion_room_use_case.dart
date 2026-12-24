import '../entities/discussion_room_entity.dart';
import '../repositories/discussion_rooms_repository.dart';

class GetDiscussionRoomUseCase {
  const GetDiscussionRoomUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<DiscussionRoomEntity> call(String id) => _repository.getRoom(id);
}
