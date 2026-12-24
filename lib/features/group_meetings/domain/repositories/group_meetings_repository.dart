import '../entities/group_meeting_entity.dart';
import '../entities/group_meeting_params.dart';

abstract class GroupMeetingsRepository {
  Future<GroupMeetingConfig> config();

  Future<GroupMeetingPage> list(GroupMeetingTab tab, {int page = 1});

  Future<GroupMeetingEntity> get(String id);

  /// The same [requestKey] never creates a second meeting.
  Future<GroupMeetingEntity> create(
    GroupMeetingDraft draft, {
    required String requestKey,
  });

  Future<GroupMeetingEntity> update(
    GroupMeetingEntity meeting,
    GroupMeetingChanges changes,
  );

  Future<GroupMeetingEntity> respond(String id, GroupMeetingReply reply);

  Future<GroupMeetingEntity> invite(
    GroupMeetingEntity meeting,
    List<String> peerIds,
  );

  Future<GroupMeetingEntity> removeGuest(
    GroupMeetingEntity meeting,
    String peerId,
  );

  Future<GroupMeetingEntity> confirm(GroupMeetingEntity meeting, String timeId);

  Future<GroupMeetingEntity> leave(String id);

  Future<GroupMeetingEntity> cancel(GroupMeetingEntity meeting);

  Future<GroupMeetingEntity> complete(
    GroupMeetingEntity meeting,
    GroupMeetingOutcome outcome,
  );
}
