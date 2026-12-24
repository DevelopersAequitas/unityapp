import '../entities/group_meeting_entity.dart';
import '../entities/group_meeting_params.dart';
import '../repositories/group_meetings_repository.dart';

class CompleteGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const CompleteGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(
    GroupMeetingEntity meeting,
    GroupMeetingOutcome outcome,
  ) => repository.complete(meeting, outcome);
}
