import '../entities/discussion_draft_entity.dart';
import '../entities/discussion_room_entity.dart';
import '../entities/discussion_rooms_page_entity.dart';
import '../entities/discussion_session_entity.dart';

abstract class DiscussionRoomsRepository {
  Future<DiscussionRoomsPageEntity> getRooms({
    required DiscussionRoomFilter filter,
    String search = '',
    String? cursor,
    String? industryId,
    String? chapterId,
  });
  Future<Map<String, String>> getIndustries();
  Future<DiscussionRoomEntity> getRoom(String id);
  Future<void> setReminder(String id, {required bool enabled});
  Future<void> cancel(String id);
  Future<void> update(DiscussionRoomEntity room, DiscussionDraftEntity draft);

  /// Returns the id of the new discussion.
  Future<String> create(DiscussionDraftEntity draft);
  Future<DiscussionInvitesEntity> invite(String id, List<String> peerIds);
}
