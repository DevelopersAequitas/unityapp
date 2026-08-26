import 'package:unity/models/member_model.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/services/connection_service.dart';

abstract class PeersRepository {
  Future<List<MemberListItem>> getDiscoverPeers({int page = 1, int? limit});
  Future<PaginatedMembersResult> getDiscoverPeersPaginated({int page = 1, int? limit});
  Future<List<MemberListItem>> searchPeers(String query);
  Future<List<MemberListItem>> getCachedDiscoverPeers();
  Future<List<ConnectionModel>> getMyConnections();
  Future<List<ConnectionRequestModel>> getIncomingRequests();
  Future<List<SentRequestModel>> getSentRequests();
  Future<void> acceptConnectionRequest(String requesterId);
  Future<void> declineConnectionRequest(String requestId);
  Future<void> cancelSentRequest(String requestId);
  Future<void> blockPeer(String userId);
  Future<void> unblockPeer(String userId);
  Future<Set<String>> getBlockedUserIds();
  Future<String?> getCurrentUserId();
  Future<Set<String>> getFollowingUserIds();
  Future<int?> getNearbyPeersCount();
}
