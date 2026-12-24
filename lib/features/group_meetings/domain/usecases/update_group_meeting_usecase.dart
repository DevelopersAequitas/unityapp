import '../entities/group_meeting_entity.dart';
import '../entities/group_meeting_params.dart';
import '../repositories/group_meetings_repository.dart';

class UpdateGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const UpdateGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(
    GroupMeetingEntity meeting,
    GroupMeetingChanges changes,
  ) => repository.update(meeting, changes);
}
