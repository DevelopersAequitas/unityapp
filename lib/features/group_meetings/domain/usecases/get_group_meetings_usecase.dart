import '../entities/group_meeting_params.dart';
import '../repositories/group_meetings_repository.dart';

class GetGroupMeetingsUseCase {
  final GroupMeetingsRepository repository;

  const GetGroupMeetingsUseCase(this.repository);

  Future<GroupMeetingPage> call(GroupMeetingTab tab, {int page = 1}) =>
      repository.list(tab, page: page);
}
