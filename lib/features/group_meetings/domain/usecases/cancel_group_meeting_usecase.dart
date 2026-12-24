import '../entities/group_meeting_entity.dart';
import '../repositories/group_meetings_repository.dart';

class CancelGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const CancelGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(GroupMeetingEntity meeting) =>
      repository.cancel(meeting);
}
