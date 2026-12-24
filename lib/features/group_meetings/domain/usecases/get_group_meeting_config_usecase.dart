import '../entities/group_meeting_params.dart';
import '../repositories/group_meetings_repository.dart';

class GetGroupMeetingConfigUseCase {
  final GroupMeetingsRepository repository;

  const GetGroupMeetingConfigUseCase(this.repository);

  Future<GroupMeetingConfig> call() => repository.config();
}
