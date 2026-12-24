import '../entities/group_meeting_entity.dart';
import '../repositories/group_meetings_repository.dart';

class LeaveGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const LeaveGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(String id) => repository.leave(id);
}
