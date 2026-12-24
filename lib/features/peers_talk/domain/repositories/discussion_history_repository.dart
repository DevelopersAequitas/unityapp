import '../../../peers/domain/entities/peer_entity.dart';
import '../entities/discussion_history_entity.dart';

abstract class DiscussionHistoryRepository {
  Future<DiscussionHistoryPageEntity> getPage(int page);

  /// Fills in the profile fields missing from a history attendee.
  Future<PeerEntity> getAttendee(PeerEntity attendee);
}
