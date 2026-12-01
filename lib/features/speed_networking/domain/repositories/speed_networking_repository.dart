import '../entities/speed_networking_history_page_entity.dart';
import '../entities/peer_profile_entity.dart';
import '../entities/speed_networking_event_entity.dart';
import '../entities/speed_networking_heartbeat_entity.dart';
import '../entities/speed_networking_match_entity.dart';
import '../entities/speed_networking_summary_entity.dart';

abstract class SpeedNetworkingRepository {
  Future<SpeedNetworkingEventEntity?> getActiveEvent();
  Future<SpeedNetworkingEventEntity?> getEventDetails(String eventId);
  Future<SpeedNetworkingMatchEntity> joinEvent(String eventId);
  Future<bool> verifyPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });
  Future<SpeedNetworkingHeartbeatEntity> sendHeartbeat(
    String eventId, {
    String? userStatus,
    int? breakRemainingSeconds,
  });
  Future<Map<String, dynamic>> registerEvent(String eventId);
  Future<SpeedNetworkingMatchEntity> getNextMatch(String eventId);
  Future<SpeedNetworkingMatchEntity?> submitMatchAction({
    required String eventId,
    required String action,
    required String peerId,
    String? channelId,
    String? matchId,
    String? reason,
    String? idempotencyKey,
  });
  Future<List<PeerProfileEntity>> getBlockedPeers();
  Future<void> blockPeer({
    required String peerId,
    String? eventId,
    String? reason,
    PeerProfileEntity? peerProfile,
  });
  Future<void> unblockPeer(String peerId);
  Future<void> leaveEvent(String eventId);
  Future<SpeedNetworkingSummaryEntity> getSummary(String eventId);
  Future<SpeedNetworkingHistoryPageEntity> getHistory({
    int page = 1,
    int perPage = 15,
  });
  Future<void> saveMeetingNotes({
    required String eventId,
    required String peerId,
    required String notes,
    String? p2pMeetingId,
  });
}
