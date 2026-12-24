import '../entities/group_meeting_entity.dart';
import '../repositories/group_meetings_repository.dart';

class InviteGroupMeetingGuestsUseCase {
  final GroupMeetingsRepository repository;

  const InviteGroupMeetingGuestsUseCase(this.repository);

  Future<GroupMeetingEntity> call(
    GroupMeetingEntity meeting,
    List<String> peerIds,
  ) => repository.invite(meeting, peerIds);
}
