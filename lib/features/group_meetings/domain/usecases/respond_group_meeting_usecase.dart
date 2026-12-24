import '../entities/group_meeting_entity.dart';
import '../entities/group_meeting_params.dart';
import '../repositories/group_meetings_repository.dart';

class RespondGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const RespondGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(String id, GroupMeetingReply reply) =>
      repository.respond(id, reply);
}
