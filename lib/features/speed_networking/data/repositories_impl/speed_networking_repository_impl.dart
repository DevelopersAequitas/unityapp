import '../../domain/entities/speed_networking_history_page_entity.dart';
import '../../domain/entities/peer_profile_entity.dart';
import '../../domain/entities/speed_networking_event_entity.dart';
import '../../domain/entities/speed_networking_heartbeat_entity.dart';
import '../../domain/entities/speed_networking_match_entity.dart';
import '../../domain/entities/speed_networking_summary_entity.dart';
import '../../domain/repositories/speed_networking_repository.dart';
import '../datasources/speed_networking_remote_datasource.dart';
import '../models/peer_profile_model.dart';
import '../models/speed_networking_event_model.dart';
import '../models/speed_networking_heartbeat_model.dart';
import '../models/speed_networking_match_model.dart';

class SpeedNetworkingRepositoryImpl implements SpeedNetworkingRepository {
  final SpeedNetworkingRemoteDataSource remoteDataSource;

  SpeedNetworkingRepositoryImpl(this.remoteDataSource);

  @override
  Future<SpeedNetworkingEventEntity?> getActiveEvent() async {
    final model = await remoteDataSource.getActiveEvent();
    if (model == null) return null;
    return _mapEventModelToEntity(model);
  }

  @override
  Future<SpeedNetworkingEventEntity?> getEventDetails(String eventId) async {
    final model = await remoteDataSource.getEventDetails(eventId);
    if (model == null) return null;
    return _mapEventModelToEntity(model);
  }

  @override
  Future<SpeedNetworkingMatchEntity> joinEvent(String eventId) async {
    final model = await remoteDataSource.joinEvent(eventId);
    return _mapMatchModelToEntity(model);
  }

  @override
  Future<bool> verifyPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) {
    return remoteDataSource.verifyPayment(
      eventId: eventId,
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
    );
  }

  @override
  Future<SpeedNetworkingHeartbeatEntity> sendHeartbeat(
    String eventId, {
    String? userStatus,
    int? breakRemainingSeconds,
  }) async {
    final model = await remoteDataSource.sendHeartbeat(
      eventId,
      userStatus: userStatus,
      breakRemainingSeconds: breakRemainingSeconds,
    );
    return _mapHeartbeatModelToEntity(model);
  }

  @override
  Future<Map<String, dynamic>> registerEvent(String eventId) {
    return remoteDataSource.registerEvent(eventId);
  }

  @override
  Future<SpeedNetworkingMatchEntity> getNextMatch(String eventId) async {
    final model = await remoteDataSource.getNextMatch(eventId);
    return _mapMatchModelToEntity(model);
  }

  @override
  Future<SpeedNetworkingMatchEntity?> submitMatchAction({
    required String eventId,
    required String action,
    required String peerId,
    String? channelId,
    String? matchId,
    String? reason,
    String? idempotencyKey,
  }) async {
    final model = await remoteDataSource.submitMatchAction(
      eventId: eventId,
      action: action,
      peerId: peerId,
      channelId: channelId,
      matchId: matchId,
      reason: reason,
      idempotencyKey: idempotencyKey,
    );
    if (model == null) return null;
    return _mapMatchModelToEntity(model);
  }

  @override
  Future<List<PeerProfileEntity>> getBlockedPeers() async {
    final models = await remoteDataSource.getBlockedPeers();
    return models.map(_mapPeerProfileModelToEntity).toList();
  }

  @override
  Future<void> blockPeer({
    required String peerId,
    String? eventId,
    String? reason,
    PeerProfileEntity? peerProfile,
  }) {
    final model = peerProfile != null
        ? PeerProfileModel(
            id: peerProfile.id,
            name: peerProfile.name,
            designation: peerProfile.designation,
            company: peerProfile.company,
            avatarUrl: peerProfile.avatarUrl,
            city: peerProfile.city,
            bio: peerProfile.bio,
            industry: peerProfile.industry,
            skills: peerProfile.skills,
            connectionStatus: peerProfile.connectionStatus,
            impactScore: peerProfile.impactScore,
            creativeUrl: peerProfile.creativeUrl,
            p2pMeetingId: peerProfile.p2pMeetingId,
            p2pLogged: peerProfile.p2pLogged,
            round: peerProfile.round,
            interactionDurationSeconds: peerProfile.interactionDurationSeconds,
            meetingNotes: peerProfile.meetingNotes,
            isFollowing: peerProfile.isFollowing,
          )
        : null;
    return remoteDataSource.blockPeer(
      peerId: peerId,
      eventId: eventId,
      reason: reason,
      peerProfile: model,
    );
  }

  @override
  Future<void> unblockPeer(String peerId) {
    return remoteDataSource.unblockPeer(peerId);
  }

  @override
  Future<void> leaveEvent(String eventId) async {
    await remoteDataSource.leaveEvent(eventId);
  }

  @override
  Future<SpeedNetworkingSummaryEntity> getSummary(String eventId) async {
    final model = await remoteDataSource.getSummary(eventId);
    return SpeedNetworkingSummaryEntity(
      completed: model.completed,
      hasMetAllPeers: model.hasMetAllPeers,
      message: model.message,
      totalRounds: model.totalRounds,
      roundsCompleted: model.roundsCompleted,
      totalInteractionsCount: model.totalInteractionsCount,
      qualifyingPeersCount: model.qualifyingPeersCount,
      lifeImpactEarned: model.lifeImpactEarned,
      coinsEarned: model.coinsEarned,
      peersMetCount: model.peersMetCount,
      interactedPeers: model.interactedPeers
          .map(_mapPeerProfileModelToEntity)
          .toList(),
    );
  }

  @override
  Future<SpeedNetworkingHistoryPageEntity> getHistory({
    int page = 1,
    int perPage = 15,
  }) async {
    final model = await remoteDataSource.getHistory(page: page, perPage: perPage);
    return model.toEntity();
  }

  @override
  Future<void> saveMeetingNotes({
    required String eventId,
    required String peerId,
    required String notes,
    String? p2pMeetingId,
  }) {
    return remoteDataSource.saveMeetingNotes(
      eventId: eventId,
      peerId: peerId,
      notes: notes,
      p2pMeetingId: p2pMeetingId,
    );
  }

  SpeedNetworkingEventEntity _mapEventModelToEntity(
    SpeedNetworkingEventModel model,
  ) {
    return SpeedNetworkingEventEntity(
      id: model.id,
      title: model.title,
      description: model.description,
      bannerUrl: model.bannerUrl,
      status: model.status,
      roundDurationSeconds: model.roundDurationSeconds,
      breakDurationSeconds: model.breakDurationSeconds,
      totalRounds: model.totalRounds,
      currentRound: model.currentRound,
      scheduledStartTime: model.scheduledStartTime,
      actualStartTime: model.actualStartTime,
      scheduledEndTime: model.scheduledEndTime,
      formattedStartAt: model.formattedStartAt,
      durationMinutes: model.durationMinutes,
      durationSeconds: model.durationSeconds,
      participantsCount: model.participantsCount,
      isRegistered: model.isRegistered,
      ticketPrice: model.ticketPrice,
      amount: model.amount,
      currency: model.currency,
      isPaid: model.isPaid,
      isFree: model.isFree,
      hasPaid: model.hasPaid,
      paymentRequired: model.paymentRequired,
      paymentStatus: model.paymentStatus,
      circleId: model.circleId,
      circleName: model.circleName,
      circleRestricted: model.circleRestricted,
      canJoin: model.canJoin,
      registrationId: model.registrationId,
      razorpayPayload: model.razorpayPayload,
      actionButton: model.actionButton,
    );
  }

  SpeedNetworkingMatchEntity _mapMatchModelToEntity(
    SpeedNetworkingMatchModel model,
  ) {
    return SpeedNetworkingMatchEntity(
      eventId: model.eventId,
      title: model.title,
      currentRound: model.currentRound,
      totalRounds: model.totalRounds,
      roundDurationSeconds: model.roundDurationSeconds,
      breakDurationSeconds: model.breakDurationSeconds,
      remainingSeconds: model.remainingSeconds,
      channelId: model.channelId,
      agoraToken: model.agoraToken,
      agoraAppId: model.agoraAppId,
      isBreakRound: model.isBreakRound,
      isWaiting: model.isWaiting,
      hasMetAllPeers: model.hasMetAllPeers,
      completed: model.completed,
      message: model.message,
      peer: model.peer != null ? _mapPeerProfileModelToEntity(model.peer!) : null,
      status: model.status,
      requiresPayment: model.requiresPayment,
      canJoin: model.canJoin,
      circleRestricted: model.circleRestricted,
      registrationId: model.registrationId,
      razorpayPayload: model.razorpayPayload,
      matchId: model.matchId,
      matchStatus: model.matchStatus,
      myDecision: model.myDecision,
      peerDecision: model.peerDecision,
      bothAccepted: model.bothAccepted,
      previewDurationSeconds: model.previewDurationSeconds,
      callStartedAt: model.callStartedAt,
      callExpiresAt: model.callExpiresAt,
      previewExpiresAt: model.previewExpiresAt,
      serverTime: model.serverTime,
      isRecycledSkip: model.isRecycledSkip,
      skipCount: model.skipCount,
      maxSkipLimit: model.maxSkipLimit,
      nextStep: model.nextStep,
      isPaused: model.isPaused,
      canExtend: model.canExtend,
      extensionUsed: model.extensionUsed,
      extendCount: model.extendCount,
      maxExtendLimit: model.maxExtendLimit,
      interactedPeers: model.interactedPeers
          .map(_mapPeerProfileModelToEntity)
          .toList(),
    );
  }

  PeerProfileEntity _mapPeerProfileModelToEntity(PeerProfileModel model) {
    return PeerProfileEntity(
      id: model.id,
      name: model.name,
      designation: model.designation,
      company: model.company,
      avatarUrl: model.avatarUrl,
      city: model.city,
      bio: model.bio,
      industry: model.industry,
      skills: model.skills,
      connectionStatus: model.connectionStatus,
      impactScore: model.impactScore,
      creativeUrl: model.creativeUrl,
      p2pMeetingId: model.p2pMeetingId,
      p2pLogged: model.p2pLogged,
      round: model.round,
      interactionDurationSeconds: model.interactionDurationSeconds,
      meetingNotes: model.meetingNotes,
      isFollowing: model.isFollowing,
    );
  }

  SpeedNetworkingHeartbeatEntity _mapHeartbeatModelToEntity(
    SpeedNetworkingHeartbeatModel model,
  ) {
    return SpeedNetworkingHeartbeatEntity(
      activeAttendeesCount: model.activeAttendeesCount,
      peersInMeetingsCount: model.peersInMeetingsCount,
      availablePeersCount: model.availablePeersCount,
      serverTime: model.serverTime,
      hasActiveMatch: model.hasActiveMatch,
      isPaused: model.isPaused,
      lastHeartbeatAt: model.lastHeartbeatAt,
      match: model.match != null ? _mapMatchModelToEntity(model.match!) : null,
      incomingMatchPeer: model.incomingMatchPeer != null
          ? _mapPeerProfileModelToEntity(model.incomingMatchPeer!)
          : null,
    );
  }
}
