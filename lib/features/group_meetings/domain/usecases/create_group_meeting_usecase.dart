import '../entities/group_meeting_entity.dart';
import '../entities/group_meeting_params.dart';
import '../repositories/group_meetings_repository.dart';

class CreateGroupMeetingUseCase {
  final GroupMeetingsRepository repository;

  const CreateGroupMeetingUseCase(this.repository);

  Future<GroupMeetingEntity> call(
    GroupMeetingDraft draft, {
    required String requestKey,
  }) => repository.create(draft, requestKey: requestKey);
}
