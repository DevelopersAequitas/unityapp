import '../entities/group_meeting_entity.dart';
import '../repositories/group_meetings_repository.dart';

class ConfirmGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const ConfirmGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(GroupMeetingEntity meeting, String timeId) =>
      repository.confirm(meeting, timeId);
}
