import '../entities/group_meeting_entity.dart';
import '../repositories/group_meetings_repository.dart';

class GetGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const GetGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(String id) => repository.get(id);
}
