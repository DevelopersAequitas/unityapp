import '../entities/group_meeting_entity.dart';
import '../repositories/group_meetings_repository.dart';

class RemoveGroupMeetingGuestUseCase {
  final GroupMeetingsRepository repository;

  const RemoveGroupMeetingGuestUseCase(this.repository);

  Future<GroupMeetingEntity> call(GroupMeetingEntity meeting, String peerId) =>
      repository.removeGuest(meeting, peerId);
}
