import '../entities/discussion_session_entity.dart';

/// Invites Peers to the discussion the user is hosting right now.
abstract class LiveInvitesRepository {
  Stream<DiscussionInviteAccessEntity> watchAccess();
  Future<DiscussionInvitesEntity> invite(List<String> peerIds);

  /// Sends direct messages and returns how many failed.
  Future<int> message(Set<String> peerIds);
}
