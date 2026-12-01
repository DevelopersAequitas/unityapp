import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_history_page_entity.dart';
import 'package:unity_app/core/cache/cache_store.dart';
import 'package:unity_app/core/network/dio_client.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/services/agora_rtc_service.dart';
import 'package:unity_app/features/events/presentation/widgets/speed_networking_banner_card.dart';
import 'package:unity_app/features/highlights/domain/entities/introduced_peer_entity.dart';
import 'package:unity_app/features/home/domain/entities/timeline_item_entity.dart';
import 'package:unity_app/features/milestones/domain/entities/milestone_entity.dart';
import 'package:unity_app/features/peers/domain/entities/bookmarked_peers_result.dart';
import 'package:unity_app/features/peers/domain/entities/geo_peer_entity.dart';
import 'package:unity_app/features/peers/domain/entities/match_peer_entity.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'package:unity_app/features/peers/domain/entities/peer_request_entity.dart';
import 'package:unity_app/features/peers/domain/repositories/peers_repository.dart';
import 'package:unity_app/features/peers/domain/usecases/follow_user_usecase.dart';
import 'package:unity_app/features/peers/domain/usecases/get_member_profile_usecase.dart';
import 'package:unity_app/features/peers/domain/usecases/send_connection_request_usecase.dart';
import 'package:unity_app/features/peers/domain/usecases/unfollow_user_usecase.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';
import 'package:unity_app/features/speed_networking/data/datasources/speed_networking_remote_datasource.dart';
import 'package:unity_app/features/speed_networking/data/models/speed_networking_heartbeat_model.dart';
import 'package:unity_app/features/speed_networking/data/models/speed_networking_match_model.dart';
import 'package:unity_app/features/speed_networking/domain/entities/peer_profile_entity.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_event_entity.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_heartbeat_entity.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_match_entity.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_summary_entity.dart';
import 'package:unity_app/features/speed_networking/domain/repositories/speed_networking_repository.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/block_speed_networking_peer_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/get_next_speed_networking_match_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/get_speed_networking_blocked_peers_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/get_speed_networking_event_details_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/get_speed_networking_summary_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/join_speed_networking_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/leave_speed_networking_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/save_speed_networking_meeting_notes_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/send_speed_networking_heartbeat_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/submit_speed_networking_match_action_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/unblock_speed_networking_peer_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/verify_speed_networking_payment_usecase.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_bloc.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_blocked_peers_bloc.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_call_coordinator.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_event.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_state.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_blocked_peers_sheet.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_completed_view.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/completed/creative/congrats_creative_card.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_leave_sheet.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_lobby_card.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_lobby_rules_card.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_match_preview_view.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_next_peer_view.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_peer_info_sheet.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_remote_video_view.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_round_finished_view.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_waiting_view.dart';

PeerProfileEntity _peer(String id, String name) => PeerProfileEntity(
      id: id,
      name: name,
      designation: 'Founder',
      company: 'Acme Inc',
      avatarUrl: '',
      city: 'Mumbai',
      bio: 'Building products',
      industry: 'Tech',
      skills: const ['SaaS'],
      connectionStatus: 'none',
    );

SpeedNetworkingMatchEntity _match({
  required String channelId,
  required PeerProfileEntity? peer,
  String matchStatus = 'preview',
  String myDecision = 'pending',
  String peerDecision = 'pending',
  bool bothAccepted = false,
  bool isWaiting = false,
  int previewDurationSeconds = 15,
  int roundDurationSeconds = 180,
  int remainingSeconds = 180,
  DateTime? callExpiresAt,
  DateTime? serverTime,
  bool isRecycledSkip = false,
  int skipCount = 0,
  int maxSkipLimit = 2,
  bool isPaused = false,
}) =>
    SpeedNetworkingMatchEntity(
      eventId: 'ev_1',
      title: 'Founders Networking',
      currentRound: 1,
      totalRounds: 5,
      roundDurationSeconds: roundDurationSeconds,
      breakDurationSeconds: 20,
      remainingSeconds: remainingSeconds,
      channelId: channelId,
      agoraToken: 'tok_$channelId',
      isBreakRound: false,
      isWaiting: isWaiting,
      hasMetAllPeers: false,
      completed: false,
      peer: peer,
      matchId: 'match_$channelId',
      matchStatus: matchStatus,
      myDecision: myDecision,
      peerDecision: peerDecision,
      bothAccepted: bothAccepted,
      previewDurationSeconds: previewDurationSeconds,
      callExpiresAt: callExpiresAt,
      serverTime: serverTime,
      isRecycledSkip: isRecycledSkip,
      skipCount: skipCount,
      maxSkipLimit: maxSkipLimit,
      isPaused: isPaused,
    );

class _FakeCallCoordinator extends SpeedNetworkingCallCoordinator {
  final List<String> joinedChannels = [];
  int leaveCount = 0;

  _FakeCallCoordinator() : super(AgoraRtcService());

  @override
  Future<void> init({
    String? appId,
    required void Function(int uid) onUserJoined,
    required void Function() onUserLeft,
    required void Function(int uid, bool muted) onRemoteVideoMuted,
    void Function(int uid, bool muted)? onRemoteAudioMuted,
  }) async {}

  @override
  Future<void> join(String channelId, String token) async {
    joinedChannels.add(channelId);
  }

  @override
  Future<void> leave() async {
    leaveCount++;
  }

  @override
  void dispose() {}
}

class _FakeSpeedNetworkingRepository implements SpeedNetworkingRepository {
  SpeedNetworkingMatchEntity joinResult;
  SpeedNetworkingMatchEntity Function()? nextMatchBuilder;
  SpeedNetworkingMatchEntity? Function(String action, String peerId)?
      matchActionBuilder;
  SpeedNetworkingHeartbeatEntity Function(String? userStatus)? heartbeatBuilder;
  SpeedNetworkingEventEntity? Function()? eventDetailsBuilder;
  Future<SpeedNetworkingSummaryEntity> Function()? summaryBuilder;
  int nextMatchCalls = 0;
  int leaveCalls = 0;

  final List<Map<String, String?>> recordedActions = [];
  final List<PeerProfileEntity> blockedPeers = [];
  final List<String> unblockedIds = [];
  final List<Map<String, String?>> savedNotes = [];

  _FakeSpeedNetworkingRepository({required this.joinResult});

  @override
  Future<SpeedNetworkingMatchEntity> joinEvent(String eventId) async =>
      joinResult;

  @override
  Future<SpeedNetworkingMatchEntity> getNextMatch(String eventId) async {
    nextMatchCalls++;
    if (nextMatchBuilder != null) return nextMatchBuilder!();
    return _match(channelId: '', peer: null, isWaiting: true);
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
    recordedActions.add({
      'action': action,
      'peerId': peerId,
      'channelId': channelId,
      'matchId': matchId,
    });
    if (matchActionBuilder != null) {
      return matchActionBuilder!(action, peerId);
    }
    return null;
  }

  @override
  Future<SpeedNetworkingHeartbeatEntity> sendHeartbeat(
    String eventId, {
    String? userStatus,
    int? breakRemainingSeconds,
  }) async {
    if (heartbeatBuilder != null) return heartbeatBuilder!(userStatus);
    return SpeedNetworkingHeartbeatEntity(
      activeAttendeesCount: 4,
      hasActiveMatch: false,
      lastHeartbeatAt: DateTime.now().toIso8601String(),
    );
  }

  @override
  Future<List<PeerProfileEntity>> getBlockedPeers() async =>
      List.unmodifiable(blockedPeers);

  @override
  Future<void> blockPeer({
    required String peerId,
    String? eventId,
    String? reason,
    PeerProfileEntity? peerProfile,
  }) async {
    if (!blockedPeers.any((p) => p.id == peerId)) {
      blockedPeers.add(peerProfile ?? _peer(peerId, 'Peer $peerId'));
    }
  }

  @override
  Future<void> unblockPeer(String peerId) async {
    unblockedIds.add(peerId);
    blockedPeers.removeWhere((p) => p.id == peerId);
  }

  @override
  Future<void> leaveEvent(String eventId) async {
    leaveCalls++;
  }

  @override
  Future<SpeedNetworkingSummaryEntity> getSummary(String eventId) async {
    if (summaryBuilder != null) return summaryBuilder!();
    return const SpeedNetworkingSummaryEntity(
      completed: true,
      hasMetAllPeers: false,
      message: 'Done',
      totalRounds: 1,
      roundsCompleted: 1,
      totalInteractionsCount: 1,
      interactedPeers: [],
    );
  }

  @override
  Future<SpeedNetworkingEventEntity?> getActiveEvent() async => null;

  @override
  Future<SpeedNetworkingEventEntity?> getEventDetails(String eventId) async =>
      eventDetailsBuilder?.call();

  @override
  Future<bool> verifyPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async =>
      true;

  @override
  Future<Map<String, dynamic>> registerEvent(String eventId) async => {};

  @override
  Future<SpeedNetworkingHistoryPageEntity> getHistory({
    int page = 1,
    int perPage = 15,
  }) async =>
      const SpeedNetworkingHistoryPageEntity(
        items: [],
        page: 1,
        hasMore: false,
      );

  @override
  Future<void> saveMeetingNotes({
    required String eventId,
    required String peerId,
    required String notes,
    String? p2pMeetingId,
  }) async {
    savedNotes.add({
      'eventId': eventId,
      'peerId': peerId,
      'notes': notes,
      'p2pMeetingId': p2pMeetingId,
    });
  }
}

SpeedNetworkingBloc _buildBloc(
  _FakeSpeedNetworkingRepository repo,
  _FakeCallCoordinator coordinator,
) {
  return SpeedNetworkingBloc(
    joinUseCase: JoinSpeedNetworkingUseCase(repo),
    heartbeatUseCase: SendSpeedNetworkingHeartbeatUseCase(repo),
    nextMatchUseCase: GetNextSpeedNetworkingMatchUseCase(repo),
    leaveUseCase: LeaveSpeedNetworkingUseCase(repo),
    verifyPaymentUseCase: VerifySpeedNetworkingPaymentUseCase(repo),
    getSummaryUseCase: GetSpeedNetworkingSummaryUseCase(repo),
    submitMatchActionUseCase: SubmitSpeedNetworkingMatchActionUseCase(repo),
    getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
    blockSpeedNetworkingPeerUseCase: BlockSpeedNetworkingPeerUseCase(repo),
    unblockSpeedNetworkingPeerUseCase: UnblockSpeedNetworkingPeerUseCase(repo),
    getEventDetailsUseCase: GetSpeedNetworkingEventDetailsUseCase(repo),
    coordinator: coordinator,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'requestPermissions') {
        return <int, int>{1: 1, 7: 1};
      }
      if (call.method == 'checkPermissionStatus') {
        return 1;
      }
      return null;
    });
  });

  test('SpeedNetworkingMatchModel.fromJson parses preview and handshake fields',
      () {
    final model = SpeedNetworkingMatchModel.fromJson({
      'event_id': 'ev_1',
      'match_id': 'm_99',
      'channel_id': 'ch_99',
      'match_status': 'preview',
      'my_decision': 'accepted',
      'peer_decision': 'pending',
      'both_accepted': false,
      'preview_duration_seconds': 20,
      'peer': {'id': 'u_2', 'name': 'Riya Sharma'},
    });

    expect(model.matchId, 'm_99');
    expect(model.channelId, 'ch_99');
    expect(model.matchStatus, 'preview');
    expect(model.myDecision, 'accepted');
    expect(model.peerDecision, 'pending');
    expect(model.bothAccepted, isFalse);
    expect(model.previewDurationSeconds, 20);
    expect(model.peer?.id, 'u_2');
    expect(model.peer?.name, 'Riya Sharma');
  });

  test(
      'Joining enters MatchPreview, Connect waits for backend mutual acceptance, then enters InCall',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final initialMatch = _match(channelId: 'ch_1', peer: peerB);
    final repo = _FakeSpeedNetworkingRepository(joinResult: initialMatch);
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    final previewState = bloc.state as SpeedNetworkingMatchPreview;
    expect(previewState.peer.id, 'peer_b');
    expect(previewState.isAcceptedByMe, isFalse);
    expect(coordinator.joinedChannels, isEmpty);

    // Peer A taps Connect; backend still pending for Peer B -> does NOT join Agora prematurely
    bloc.add(const AcceptMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(
      repo.recordedActions.any(
        (a) => a['action'] == 'connect' && a['peerId'] == 'peer_b',
      ),
      isTrue,
    );
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).isAcceptedByMe, isTrue);
    expect(coordinator.joinedChannels, isEmpty);

    // Heartbeat returns backend-confirmed bothAccepted -> enters InCall & joins Agora
    repo.heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
          activeAttendeesCount: 2,
          peersInMeetingsCount: 2,
          hasActiveMatch: true,
          lastHeartbeatAt: DateTime.now().toIso8601String(),
          match: _match(
            channelId: 'ch_1',
            peer: peerB,
            matchStatus: 'in_call',
            myDecision: 'accepted',
            peerDecision: 'accepted',
            bothAccepted: true,
          ),
        );
    bloc.add(const HeartbeatTriggered());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<SpeedNetworkingInCall>());
    final inCall = bloc.state as SpeedNetworkingInCall;
    expect(inCall.match.peer?.id, 'peer_b');
    expect(coordinator.joinedChannels, ['ch_1']);

    await bloc.close();
  });

  test('Connect transitions immediately when backend confirms bothAccepted',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final initialMatch = _match(channelId: 'ch_2', peer: peerB);
    final repo = _FakeSpeedNetworkingRepository(joinResult: initialMatch)
      ..matchActionBuilder = (action, peerId) {
        if (action == 'connect') {
          return _match(
            channelId: 'ch_2',
            peer: peerB,
            matchStatus: 'in_call',
            myDecision: 'accepted',
            peerDecision: 'accepted',
            bothAccepted: true,
          );
        }
        return null;
      };
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());

    bloc.add(const AcceptMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<SpeedNetworkingInCall>());
    expect(coordinator.joinedChannels, ['ch_2']);

    await bloc.close();
  });

  test(
      'Skip sends skip action, moves to Find Next Peer without auto-matching, and only matches after explicit Find Next Peer press',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final peerC = _peer('peer_c', 'Peer C');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    )..nextMatchBuilder = () => _match(channelId: 'ch_2', peer: peerC);

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      (bloc.state as SpeedNetworkingMatchPreview).peer.id,
      'peer_b',
    );

    bloc.add(const DeclineMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(
      repo.recordedActions.any(
        (a) => a['action'] == 'skip' && a['peerId'] == 'peer_b',
      ),
      isTrue,
    );
    // Must stay on Find Next Peer screen and NOT auto-call getNextMatch
    expect(repo.nextMatchCalls, 0);
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());
    expect(
      (bloc.state as SpeedNetworkingNextPeerRequired).reason,
      NextPeerRequiredReason.skipped,
    );

    // Explicit press on Find Next Peer -> fetches Peer C
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repo.nextMatchCalls, 1);
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect(
      (bloc.state as SpeedNetworkingMatchPreview).peer.id,
      'peer_c',
    );

    await bloc.close();
  });

  test(
      'Block scopes to Speed Networking, navigates directly to next peer/waiting, blocks future matches, and Unblock restores',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final peerC = _peer('peer_c', 'Peer C');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    )..nextMatchBuilder = () => _match(channelId: 'ch_2', peer: peerC);

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());

    // Block Peer B -> immediately advances into next eligible peer (no intermediate Find Next Peer screen)
    bloc.add(BlockAndSkipPeer(peer: peerB));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(repo.blockedPeers.map((p) => p.id), contains('peer_b'));
    expect(
      repo.recordedActions.any(
        (a) => a['action'] == 'block' && a['peerId'] == 'peer_b',
      ),
      isTrue,
    );
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect(
      (bloc.state as SpeedNetworkingMatchPreview).peer.id,
      'peer_c',
    );

    // Even if backend somehow returned blocked peerB (even marked recycled), client blocks it
    repo.nextMatchBuilder = () => _match(
          channelId: 'ch_9',
          peer: peerB,
          isRecycledSkip: true,
        );
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingWaitingRoom>());

    // Unblock Peer B -> eligible again on explicit Find Next Peer
    bloc.add(const UnblockPeerFromMatching('peer_b'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repo.unblockedIds, contains('peer_b'));
    expect(repo.blockedPeers, isEmpty);

    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_b');

    await bloc.close();
  });

  test(
      'MatchPreview countdown expiration reconciles connect with backend to auto-connect peers',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final initialMatch = _match(
      channelId: 'ch_auto',
      peer: peerB,
      previewDurationSeconds: 2,
    );
    final repo = _FakeSpeedNetworkingRepository(joinResult: initialMatch)
      ..matchActionBuilder = (action, peerId) {
        if (action == 'connect') {
          return _match(
            channelId: 'ch_auto',
            peer: peerB,
            matchStatus: 'in_call',
            myDecision: 'accepted',
            peerDecision: 'accepted',
            bothAccepted: true,
          );
        }
        return null;
      };
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).secondsRemaining, 2);

    bloc.add(const MatchPreviewTimerTicked());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((bloc.state as SpeedNetworkingMatchPreview).secondsRemaining, 1);

    bloc.add(const MatchPreviewTimerTicked());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(
      repo.recordedActions.any(
        (a) => a['action'] == 'connect' && a['peerId'] == 'peer_b',
      ),
      isTrue,
    );
    expect(bloc.state, isA<SpeedNetworkingInCall>());
    expect(coordinator.joinedChannels, ['ch_auto']);

    await bloc.close();
  });

  testWidgets(
      'Waiting view renders prominent backend live participant count and Finding your next match copy',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpeedNetworkingWaitingView(
            attendeesCount: 12,
            peersInMeetingsCount: 9,
            availablePeersCount: 3,
            message:
                "We're looking for an available peer so you can continue building meaningful connections.",
            onLeave: () {},
          ),
        ),
      ),
    );

    expect(find.text('9'), findsOneWidget);
    expect(find.text('Peers are currently in meetings'), findsOneWidget);
    expect(find.text('3 available now'), findsNothing);
    expect(find.text('Finding your next match'), findsOneWidget);
    expect(find.text('Quick Tip for Founders'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'MatchPreview shows Match Found card layout with Continue button text',
      (tester) async {
    final peerB = _peer('peer_b', 'Chirag Mali');
    await tester.pumpWidget(
      MaterialApp(
        home: SpeedNetworkingMatchPreviewView(
          peer: peerB,
          secondsRemaining: 11,
          onAccept: () {},
          onDecline: () {},
          onBlock: () {},
          onOpenBlockedPeers: () {},
          onLeave: () {},
        ),
      ),
    );

    expect(find.text('MATCH FOUND'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Auto-connects in 11s unless skipped'), findsOneWidget);
    expect(find.text('Skip (11s)'), findsOneWidget);
    expect(find.textContaining('Continue ('), findsNothing);
    expect(find.textContaining('Connect ('), findsNothing);
    expect(find.text('CHIRAG MALI'), findsOneWidget);
    expect(find.text('ACME INC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Lobby card and rules card follow clean text without Paid/Free tags or emojis',
      (tester) async {
    final event = SpeedNetworkingEventEntity(
      id: 'sn_1',
      title: 'Founders Speed Networking',
      description: 'Connect with verified peers across chapters.',
      bannerUrl: '',
      status: 'live',
      roundDurationSeconds: 180,
      breakDurationSeconds: 20,
      totalRounds: 5,
      currentRound: 1,
      scheduledStartTime: '',
      actualStartTime: '',
      participantsCount: 12,
      isRegistered: true,
      isPaid: true,
      isFree: false,
      ticketPrice: 499,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SpeedNetworkingLobbyCard(event: event),
                SpeedNetworkingLobbyRulesCard(event: event),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('LIVE NOW'), findsOneWidget);
    expect(find.textContaining('🔴'), findsNothing);
    expect(find.text('Paid'), findsNothing);
    expect(find.text('Free'), findsNothing);
    expect(find.textContaining('Starts in'), findsNothing);
    expect(find.textContaining('20s break'), findsNothing);
    expect(find.text('3m per round'), findsOneWidget);
    expect(find.text('How Speed Networking Works'), findsOneWidget);
    expect(find.textContaining('Peer Matching'), findsOneWidget);
    expect(find.textContaining('Join the Live Pool'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test(
      'Two peers finishing a round stay in WaitingRoom until event end time passes',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final futureEndIso =
        DateTime.now().add(const Duration(minutes: 20)).toUtc().toIso8601String();
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_1',
        peer: peerB,
        matchStatus: 'in_call',
        myDecision: 'accepted',
        peerDecision: 'accepted',
        bothAccepted: true,
      ),
    );
    repo.eventDetailsBuilder = () => SpeedNetworkingEventEntity(
          id: 'ev_1',
          title: 'Founders Networking',
          description: '',
          bannerUrl: '',
          status: 'live',
          roundDurationSeconds: 180,
          breakDurationSeconds: 20,
          totalRounds: 5,
          currentRound: 1,
          scheduledStartTime: DateTime.now()
              .subtract(const Duration(minutes: 5))
              .toUtc()
              .toIso8601String(),
          actualStartTime: '',
          scheduledEndTime: futureEndIso,
          participantsCount: 2,
          isRegistered: true,
        );
    repo.nextMatchBuilder = () => const SpeedNetworkingMatchEntity(
          eventId: 'ev_1',
          title: 'Founders Networking',
          currentRound: 1,
          totalRounds: 5,
          roundDurationSeconds: 180,
          breakDurationSeconds: 20,
          remainingSeconds: 0,
          channelId: '',
          agoraToken: '',
          isBreakRound: false,
          isWaiting: false,
          hasMetAllPeers: true,
          completed: true,
          message: 'You have met all currently online peers.',
        );

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingInCall>());

    // Complete round 1 with Peer B
    bloc.add(const RoundEnded());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingRoundFinished>());

    // Tap Find Next Peer before event end time -> stays in WaitingRoom even when backend sends completed/hasMetAllPeers
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingWaitingRoom>());
    expect(
      (bloc.state as SpeedNetworkingWaitingRoom).message,
      "We're looking for an available peer so you can continue building meaningful connections.",
    );

    // Even if heartbeat returns the already-met Peer B or hasMetAllPeers before end time, remain in WaitingRoom
    repo.heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
          activeAttendeesCount: 2,
          hasActiveMatch: true,
          match: _match(channelId: 'ch_repeat', peer: peerB),
          lastHeartbeatAt: DateTime.now().toIso8601String(),
        );
    bloc.add(const HeartbeatTriggered());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingWaitingRoom>());

    // When backend signals event itself has ended, transition cleanly to Completed
    repo.heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
          activeAttendeesCount: 2,
          hasActiveMatch: false,
          match: const SpeedNetworkingMatchEntity(
            eventId: 'ev_1',
            title: 'Founders Networking',
            currentRound: 1,
            totalRounds: 5,
            roundDurationSeconds: 180,
            breakDurationSeconds: 20,
            remainingSeconds: 0,
            channelId: '',
            agoraToken: '',
            isBreakRound: false,
            isWaiting: false,
            hasMetAllPeers: true,
            completed: true,
            status: 'event_ended',
            message: 'Event time has ended.',
          ),
          lastHeartbeatAt: DateTime.now().toIso8601String(),
        );
    bloc.add(const HeartbeatTriggered());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingCompleted>());
    expect(
      (bloc.state as SpeedNetworkingCompleted)
          .interactedPeers
          .map((p) => p.id),
      contains('peer_b'),
    );

    await bloc.close();
  });

  test(
      'Skipped peer is excluded for current session and does not immediately reappear',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final peerC = _peer('peer_c', 'Peer C');
    final futureEndIso =
        DateTime.now().add(const Duration(minutes: 20)).toUtc().toIso8601String();
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    );
    repo.eventDetailsBuilder = () => SpeedNetworkingEventEntity(
          id: 'ev_1',
          title: 'Founders Networking',
          description: '',
          bannerUrl: '',
          status: 'live',
          roundDurationSeconds: 180,
          breakDurationSeconds: 20,
          totalRounds: 5,
          currentRound: 1,
          scheduledStartTime: DateTime.now()
              .subtract(const Duration(minutes: 5))
              .toUtc()
              .toIso8601String(),
          actualStartTime: '',
          scheduledEndTime: futureEndIso,
          participantsCount: 3,
          isRegistered: true,
        );

    var nextCalls = 0;
    repo.nextMatchBuilder = () {
      nextCalls++;
      if (nextCalls == 1) {
        return _match(channelId: 'ch_2', peer: peerC);
      }
      // Even if backend returns skipped peerB again, client excludes it
      return _match(channelId: 'ch_repeat_b', peer: peerB);
    };

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_b');

    // Skip Peer B -> goes to Find Next Peer
    bloc.add(const DeclineMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());

    // Explicit Find Next Peer -> gets Peer C
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_c');

    // Skip Peer C -> goes to Find Next Peer
    bloc.add(const DeclineMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());

    // Explicit Find Next Peer -> skipped Peer B MUST NOT reappear!
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());
    expect(
      (bloc.state as SpeedNetworkingNextPeerRequired).noPeersAvailable,
      isTrue,
    );

    await bloc.close();
  });

  test(
      'SyncBlockedPeers removes peers blocked via Blocked Peers screen from current preview',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final peerC = _peer('peer_c', 'Peer C');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    )..nextMatchBuilder = () => _match(channelId: 'ch_2', peer: peerC);

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_b');

    // Simulate blocking Peer B externally from the Blocked Peers screen
    await repo.blockPeer(peerId: 'peer_b', peerProfile: peerB);
    bloc.add(const SyncBlockedPeers());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());
    expect(
      (bloc.state as SpeedNetworkingNextPeerRequired).reason,
      NextPeerRequiredReason.blocked,
    );

    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_c');

    await bloc.close();
  });

  testWidgets(
      'BlockedPeers full screen renders Block More Peers, Unblock Peer, and multi-select sheet blocks selected peers',
      (tester) async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    );
    await repo.blockPeer(peerId: 'peer_b', peerProfile: peerB);

    final directoryPeers = <PeerEntity>[
      const PeerEntity(
        id: 'peer_b',
        displayName: 'Peer B',
        designation: 'Founder',
        companyName: 'Acme Inc',
        city: 'Mumbai',
      ),
      const PeerEntity(
        id: 'peer_c',
        displayName: 'Aarav Patel',
        designation: 'CTO',
        companyName: 'ScaleLabs',
        city: 'Ahmedabad',
      ),
      const PeerEntity(
        id: 'peer_d',
        displayName: 'Meera Shah',
        designation: 'Product Lead',
        companyName: 'FinStack',
        city: 'Bengaluru',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<SpeedNetworkingBlockedPeersBloc>(
          create: (_) => SpeedNetworkingBlockedPeersBloc(
            getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
            unblockPeerUseCase: UnblockSpeedNetworkingPeerUseCase(repo),
            blockPeerUseCase: BlockSpeedNetworkingPeerUseCase(repo),
          )..add(const LoadBlockedPeers()),
          child: SpeedNetworkingBlockedPeersSheet(
            loadPeersOverride: ({String? search}) async {
              if (search == null || search.isEmpty) return directoryPeers;
              return directoryPeers
                  .where(
                    (p) => p.displayName
                        .toLowerCase()
                        .contains(search.toLowerCase()),
                  )
                  .toList();
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Blocked Peers'), findsOneWidget);
    expect(find.text('Block More'), findsOneWidget);
    expect(find.text('Unblock All'), findsOneWidget);
    expect(find.text('Unblock Peer'), findsOneWidget);
    expect(find.text('Peer B'), findsOneWidget);

    // Open Block More bottom sheet
    await tester.tap(find.text('Block More'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Block Peers from Directory'), findsOneWidget);
    expect(find.text('Select Peers to Block'), findsOneWidget);
    expect(find.text('Aarav Patel'), findsOneWidget);
    expect(find.text('Meera Shah'), findsOneWidget);
    // Already-blocked Peer B must be excluded from directory selector
    expect(find.text('Peer B'), findsOneWidget);

    await tester.tap(find.text('Aarav Patel'));
    await tester.pump();
    await tester.tap(find.text('Meera Shah'));
    await tester.pump();

    expect(find.text('Block Selected Peers (2)'), findsOneWidget);
    await tester.tap(find.text('Block Selected Peers (2)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 3));

    expect(
      repo.blockedPeers.map((p) => p.id),
      containsAll(['peer_b', 'peer_c', 'peer_d']),
    );
    expect(find.text('Aarav Patel'), findsOneWidget);
    expect(find.text('Meera Shah'), findsOneWidget);
  });

  testWidgets(
      'SpeedNetworkingBannerCard shows only LIVE NOW, event title, Join button without extra text or image container box',
      (tester) async {
    final now = DateTime.now().toUtc();
    final liveEvent = SpeedNetworkingEventEntity(
      id: 'sn_live_1',
      title: 'Founders Connect Live',
      description: 'Live networking',
      bannerUrl: '',
      status: 'live',
      roundDurationSeconds: 180,
      breakDurationSeconds: 20,
      totalRounds: 5,
      currentRound: 1,
      scheduledStartTime: now.subtract(const Duration(minutes: 5)).toIso8601String(),
      actualStartTime: now.subtract(const Duration(minutes: 5)).toIso8601String(),
      scheduledEndTime: now.add(const Duration(minutes: 25)).toIso8601String(),
      participantsCount: 10,
      isRegistered: true,
    );

    SpeedNetworkingEventEntity? openedEvent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpeedNetworkingBannerCard(
            fetchActiveEventOverride: () async => liveEvent,
            onJoinTapOverride: (_, event) async {
              openedEvent = event;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('LIVE NOW'), findsOneWidget);
    expect(find.text('Founders Connect Live'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
    expect(find.textContaining('1-on-1 Video Match'), findsNothing);
    expect(find.textContaining('1-on-1 Fast-Track'), findsNothing);
    expect(find.textContaining('Rounds'), findsNothing);
    expect(find.text('Join Lobby'), findsNothing);

    final imageWidget = find.byType(Image);
    expect(imageWidget, findsOneWidget);
    // Ensure Image is not wrapped inside a Container box
    final ancestorContainers = find.ancestor(
      of: imageWidget,
      matching: find.byType(Container),
    );
    // Only the outer banner Container card wraps the Row, not an inner image box container
    expect(ancestorContainers, findsOneWidget);

    await tester.tap(find.text('Join'));
    await tester.pump();

    expect(openedEvent?.id, 'sn_live_1');
  });

  testWidgets(
      'SpeedNetworkingCompletedView shows AppBar event name, aligned totals, peer list without overflow, Give Referral and Meeting Notes',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final peerB = _peer('peer_b', 'Rahul Parmar');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    );
    PeerEntity? referralPeerArg;

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.addReferral: (ctx) {
            final args = ModalRoute.of(ctx)?.settings.arguments;
            if (args is PeerEntity) referralPeerArg = args;
            return const Scaffold(body: Text('Add Referral Destination'));
          },
        },
        home: SpeedNetworkingCompletedView(
          eventId: 'ev_101',
          eventTitle: 'Founders Collaboration Night',
          message: 'Done',
          roundsCompleted: 1,
          interactedPeers: [peerB],
          saveMeetingNotesUseCase: SaveSpeedNetworkingMeetingNotesUseCase(repo),
          onExit: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Founders Collaboration Night'), findsOneWidget);
    expect(find.text('PEERS GLOBAL • COLLABORATION COMPLETED'), findsNothing);
    expect(find.byType(CongratsCreativeCard), findsOneWidget);
    expect(find.text('Lives Impacted'), findsOneWidget);
    expect(find.text('Coins Earned'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    expect(find.text('+5'), findsNothing);
    expect(find.text('Peers Joined (1)'), findsOneWidget);
    expect(find.text('RAHUL PARMAR'), findsOneWidget);
    expect(find.text('PRO'), findsOneWidget);
    expect(find.text('Mumbai'), findsOneWidget);
    expect(find.text('Founder · Acme Inc'), findsOneWidget);
    expect(find.text('Tech'), findsOneWidget);
    expect(find.text('GIVE REFERRAL'), findsOneWidget);
    expect(find.text('MEETING NOTES'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_outlined), findsNothing);
    expect(find.byIcon(Icons.bookmark_rounded), findsNothing);
    expect(tester.takeException(), isNull);

    // Save meeting notes for peerB
    await tester.ensureVisible(find.text('MEETING NOTES'));
    await tester.pump();
    await tester.tap(find.text('MEETING NOTES'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(
      find.byType(TextField),
      'Follow up on distribution partnership.',
    );
    await tester.tap(find.text('Save Notes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 3));

    expect(
      repo.savedNotes.any(
        (n) =>
            n['eventId'] == 'ev_101' &&
            n['peerId'] == 'peer_b' &&
            n['notes'] == 'Follow up on distribution partnership.',
      ),
      isTrue,
    );
    expect(find.text('Follow up on distribution partnership.'), findsOneWidget);
    expect(find.text('EDIT NOTES'), findsOneWidget);

    // Tap GIVE REFERRAL -> opens AddReferral route with PeerEntity pre-filled
    ScaffoldMessenger.of(tester.element(find.text('GIVE REFERRAL')))
        .removeCurrentSnackBar();
    await tester.ensureVisible(find.text('GIVE REFERRAL'));
    await tester.pump();
    await tester.tap(find.text('GIVE REFERRAL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Add Referral Destination'), findsOneWidget);
    expect(referralPeerArg?.id, 'peer_b');
    expect(referralPeerArg?.displayName, 'Rahul Parmar');
  });

  testWidgets('SpeedNetworkingRoundFinishedView hides break options',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SpeedNetworkingRoundFinishedView(
          lastMetPeer: _peer('peer_b', 'Rahul Parmar'),
          currentRound: 1,
          totalRounds: 0,
          onFindNextMatch: () {},
          onTakeBreak: (_) {},
          onLeave: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Find Next Peer'), findsOneWidget);
    expect(find.text('Need a Breather?'), findsNothing);
    expect(find.text('5 Min Break'), findsNothing);
    expect(find.text('10 Min Break'), findsNothing);
    expect(find.textContaining('take a break'), findsNothing);
  });

  testWidgets(
      'SpeedNetworkingCompletedView calls Connect and Follow/Unfollow APIs directly without PeersBloc',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final peersRepo = _FakePeersRepository(
      profile: const ProfileEntity(
        id: 'peer_b',
        displayName: 'Rahul Parmar',
        lifeImpactedCount: 42,
        isFollowing: false,
        isConnected: false,
        isRequested: false,
        connectionStatus: 'none',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SpeedNetworkingCompletedView(
          eventId: 'ev_102',
          eventTitle: 'Founders Night',
          message: 'Done',
          roundsCompleted: 1,
          interactedPeers: [_peer('peer_b', 'Rahul Parmar')],
          getMemberProfileUseCase: GetMemberProfileUseCase(peersRepo),
          sendConnectionRequestUseCase: SendConnectionRequestUseCase(peersRepo),
          followUserUseCase: FollowUserUseCase(peersRepo),
          unfollowUserUseCase: UnfollowUserUseCase(peersRepo),
          onExit: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('42'), findsOneWidget);
    expect(find.text('CONNECT'), findsOneWidget);
    expect(find.text('FOLLOW'), findsOneWidget);

    await tester.ensureVisible(find.text('CONNECT'));
    await tester.pump();
    await tester.tap(find.text('CONNECT'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(peersRepo.requestedConnectionIds, ['peer_b']);
    expect(find.text('REQUESTED'), findsOneWidget);

    await tester.ensureVisible(find.text('FOLLOW'));
    await tester.pump();
    await tester.tap(find.text('FOLLOW'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(peersRepo.followedUserIds, ['peer_b']);
    expect(find.text('FOLLOWING'), findsOneWidget);

    await tester.ensureVisible(find.text('FOLLOWING'));
    await tester.pump();
    await tester.tap(find.text('FOLLOWING'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(peersRepo.unfollowedUserIds, ['peer_b']);
    expect(find.text('FOLLOW'), findsOneWidget);
  });

  test(
      'SpeedNetworkingRemoteDataSourceImpl excludes skipped peers from summary and history',
      () async {
    final cache = _InMemoryCacheStore();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'));
    final client = DioClient(cacheStore: cache, customDio: dio);
    dio.httpClientAdapter = _FakeSpeedNetworkingHttpAdapter();
    final ds = SpeedNetworkingRemoteDataSourceImpl(client);

    await ds.joinEvent('ev_skip_test');
    await ds.submitMatchAction(
      eventId: 'ev_skip_test',
      action: 'skip',
      peerId: 'peer_skipped',
      channelId: 'ch_skip',
    );
    await ds.submitMatchAction(
      eventId: 'ev_skip_test',
      action: 'connect',
      peerId: 'peer_connected',
      channelId: 'ch_conn',
    );

    final summary = await ds.getSummary('ev_skip_test');
    expect(summary.interactedPeers.map((p) => p.id).toList(), ['peer_connected']);

    final history = (await ds.getHistory()).items;
    expect(history.length, 1);
    final evPeers = history.first['interacted_peers'] as List;
    expect(evPeers.length, 1);
    expect((evPeers.first as Map)['id'], 'peer_connected');
  });

  test(
      'SpeedNetworkingBloc tracks call duration: <120s sets p2pLogged=false, >=120s sets p2pLogged=true',
      () async {
    final peerShort = _peer('peer_short', 'Short Peer');
    final peerLong = _peer('peer_long', 'Long Peer');
    var callIdx = 0;

    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_short',
        peer: peerShort,
        matchStatus: 'in_call',
        myDecision: 'accepted',
        peerDecision: 'accepted',
        bothAccepted: true,
      ),
    );
    repo.nextMatchBuilder = () {
      callIdx++;
      if (callIdx == 1) {
        return _match(
          channelId: 'ch_long',
          peer: peerLong,
          matchStatus: 'in_call',
          myDecision: 'accepted',
          peerDecision: 'accepted',
          bothAccepted: true,
        );
      }
      return const SpeedNetworkingMatchEntity(
        eventId: 'ev_1',
        title: 'Founders Networking',
        currentRound: 2,
        totalRounds: 5,
        roundDurationSeconds: 180,
        breakDurationSeconds: 20,
        remainingSeconds: 0,
        channelId: '',
        agoraToken: '',
        isBreakRound: false,
        isWaiting: false,
        hasMetAllPeers: true,
        completed: true,
        status: 'event_ended',
      );
    };

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    // 1. First call ends after 30s (< 120s)
    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingInCall>());
    for (int i = 0; i < 30; i++) {
      bloc.add(const CallTimerTicked());
    }
    bloc.add(const RoundEnded());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingRoundFinished>());
    final afterShort = bloc.state as SpeedNetworkingRoundFinished;
    final recordedShort =
        afterShort.interactedPeers.firstWhere((p) => p.id == 'peer_short');
    expect(recordedShort.interactionDurationSeconds, 30);
    expect(recordedShort.p2pLogged, isFalse);
    expect(recordedShort.isQualifiedForRewards, isFalse);

    // 2. Second call lasts 125s (>= 120s)
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingInCall>());
    for (int i = 0; i < 125; i++) {
      bloc.add(const CallTimerTicked());
    }
    bloc.add(const RoundEnded());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingRoundFinished>());
    final afterLong = bloc.state as SpeedNetworkingRoundFinished;
    final recordedLong =
        afterLong.interactedPeers.firstWhere((p) => p.id == 'peer_long');
    expect(recordedLong.interactionDurationSeconds, 125);
    expect(recordedLong.p2pLogged, isTrue);
    expect(recordedLong.isQualifiedForRewards, isTrue);

    await bloc.close();
  });

  testWidgets(
      'SpeedNetworkingCompletedView and LobbyRulesCard gate <2min rewards and show normal note',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final shortPeer = _peer('peer_short', 'Short Peer')
        .copyWith(interactionDurationSeconds: 45, p2pLogged: false);
    final longPeer = _peer('peer_long', 'Long Peer')
        .copyWith(interactionDurationSeconds: 150, p2pLogged: true);

    await tester.pumpWidget(
      MaterialApp(
        home: SpeedNetworkingCompletedView(
          eventId: 'ev_2min',
          eventTitle: 'Founders Night',
          message: 'Done',
          roundsCompleted: 2,
          interactedPeers: [shortPeer, longPeer],
          onExit: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1'), findsOneWidget); // 1 successful P2P meeting (>= 2 min)
    expect(find.text('+1'), findsOneWidget); // Only 1 qualified >= 120s
    expect(find.text('+3,000'), findsOneWidget); // Only 1 * 3,000 Coins
    expect(
      find.text(
        'Note: A minimum 2-minute connection is required to log a P2P meeting and earn Life Impact and Coins.',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SpeedNetworkingLobbyRulesCard(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.text(
        'Note: A minimum 2-minute connection is required to log a P2P meeting and earn Life Impact and Coins.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'SpeedNetworkingPeerInfoSheet shows full PeerCard details and SpeedNetworkingRemoteVideoView shows large avatar and name when camera is off',
      (tester) async {
    final incompletePeer = const PeerProfileEntity(
      id: 'peer_cam',
      name: 'Chirag Mali',
      designation: '',
      company: '',
      avatarUrl: '',
      city: '',
      bio: '',
      industry: '',
      skills: [],
      connectionStatus: 'none',
      impactScore: 0,
    );
    final peersRepo = _FakePeersRepository(
      profile: const ProfileEntity(
        id: 'peer_cam',
        displayName: 'Chirag Mali',
        designation: 'Technical Consultant',
        companyName: 'Peers Global',
        businessCategory: 'Information Technology',
        city: ProfileCityEntity(name: 'Ahmedabad'),
        lifeImpactedCount: 318,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              SpeedNetworkingRemoteVideoView(
                remoteUid: 42,
                isRemoteVideoMuted: true,
                channelId: 'ch_cam',
                peer: incompletePeer,
                agoraService: AgoraRtcService(),
              ),
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: SpeedNetworkingPeerInfoSheet(
                  peer: incompletePeer,
                  getMemberProfileUseCase: GetMemberProfileUseCase(peersRepo),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Bottom overlay card shows PeerCard-aligned details
    expect(find.text('CHIRAG MALI'), findsOneWidget);
    expect(find.text('PRO'), findsOneWidget);
    expect(find.text('Ahmedabad'), findsOneWidget);
    expect(find.text('Technical Consultant · Peers Global'), findsOneWidget);
    expect(find.text('Information Technology'), findsOneWidget);
    expect(find.text('318'), findsOneWidget);

    // Center camera-off view shows larger avatar + name + status without duplicate role text
    expect(find.text('Chirag Mali'), findsOneWidget);
    expect(find.text('Camera is turned off'), findsOneWidget);
    expect(find.textContaining('Technical Consultant •'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ===========================================================================
  // Phase 11 Extended Lifecycle, Concurrency, Timer & UI Verification Tests
  // ===========================================================================

  test(
      'Skip + simultaneous Peer Connect race: Skip wins when meeting is uncommitted',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_race', peer: peerB),
    )..matchActionBuilder = (action, peerId) {
        if (action == 'skip') {
          // Concurrent Connect from peerB already landed on server as pending accept
          return _match(
            channelId: 'ch_race',
            peer: peerB,
            matchStatus: 'skipped',
            myDecision: 'skip',
            peerDecision: 'accepted',
            bothAccepted: false,
            isWaiting: true,
          );
        }
        return null;
      };
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());

    // User A presses Skip while User B pressed Connect simultaneously
    bloc.add(const DeclineMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Must NOT enter SpeedNetworkingInCall; must stop at Find Next Peer
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());
    expect(coordinator.joinedChannels, isEmpty);

    await bloc.close();
  });

  test(
      'Concurrent Block + Connect resolves cleanly, never connects blocked peer, and goes directly to WaitingRoom',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_block_race', peer: peerB),
    )..matchActionBuilder = (action, peerId) {
        return _match(
          channelId: 'ch_block_race',
          peer: peerB,
          matchStatus: 'blocked',
          myDecision: 'block',
          peerDecision: 'accepted',
          bothAccepted: false,
          isWaiting: true,
        );
      };
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    bloc.add(BlockAndSkipPeer(peer: peerB));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<SpeedNetworkingWaitingRoom>());
    expect(coordinator.joinedChannels, isEmpty);

    await bloc.close();
  });

  test('Duplicate AcceptMatchedPeer taps only trigger one connect API call',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_idem', peer: peerB),
    );
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    bloc.add(const AcceptMatchedPeer());
    bloc.add(const AcceptMatchedPeer());
    bloc.add(const AcceptMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 60));

    final connectCalls = repo.recordedActions
        .where((a) => a['action'] == 'connect')
        .toList();
    expect(connectCalls.length, 1);

    await bloc.close();
  });

  test(
      'Scenario A: NextPeerDuringCallRequested skips RoundFinished screen and goes directly to next peer',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final peerC = _peer('peer_c', 'Peer C');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_1',
        peer: peerB,
        matchStatus: 'in_call',
        myDecision: 'accepted',
        peerDecision: 'accepted',
        bothAccepted: true,
        roundDurationSeconds: 300,
        remainingSeconds: 300,
      ),
    )..nextMatchBuilder = () => _match(channelId: 'ch_2', peer: peerC);

    final emittedStates = <SpeedNetworkingState>[];
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);
    final sub = bloc.stream.listen(emittedStates.add);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingInCall>());

    // Press Next Peer during active call (after 2 mins of a 5-min meeting)
    bloc.add(const NextPeerDuringCallRequested());
    await Future<void>.delayed(const Duration(milliseconds: 60));

    // Must NOT emit SpeedNetworkingRoundFinished or SpeedNetworkingNextPeerRequired!
    expect(emittedStates.whereType<SpeedNetworkingRoundFinished>(), isEmpty);
    expect(emittedStates.whereType<SpeedNetworkingNextPeerRequired>(), isEmpty);
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_c');

    await sub.cancel();
    await bloc.close();
  });

  test(
      'Scenario B: Natural meeting expiration shows SpeedNetworkingRoundFinished without auto-connecting',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_exp',
        peer: peerB,
        matchStatus: 'in_call',
        myDecision: 'accepted',
        peerDecision: 'accepted',
        bothAccepted: true,
        roundDurationSeconds: 300,
        remainingSeconds: 1,
      ),
    );
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingInCall>());
    expect((bloc.state as SpeedNetworkingInCall).secondsRemaining, 1);

    bloc.add(const CallTimerTicked());
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(bloc.state, isA<SpeedNetworkingRoundFinished>());
    expect(repo.nextMatchCalls, 0);

    await bloc.close();
  });

  test(
      'Backend-configured 5-min and 10-min durations and server UTC expiration timestamps are respected',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final nowUtc = DateTime.now().toUtc();

    // 5-minute configuration (300s)
    final repo5 = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_5m',
        peer: peerB,
        matchStatus: 'in_call',
        bothAccepted: true,
        roundDurationSeconds: 300,
        remainingSeconds: 300,
        serverTime: nowUtc,
        callExpiresAt: nowUtc.add(const Duration(minutes: 5)),
      ),
    );
    final bloc5 = _buildBloc(repo5, _FakeCallCoordinator());
    bloc5.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc5.state, isA<SpeedNetworkingInCall>());
    expect((bloc5.state as SpeedNetworkingInCall).secondsRemaining, 300);
    await bloc5.close();

    // 10-minute configuration (600s) + drift sync correction + lifecycle resume expiry
    final repo10 = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_10m',
        peer: peerB,
        matchStatus: 'in_call',
        bothAccepted: true,
        roundDurationSeconds: 600,
        remainingSeconds: 600,
        serverTime: nowUtc,
        callExpiresAt: nowUtc.add(const Duration(minutes: 10)),
      ),
    );
    final bloc10 = _buildBloc(repo10, _FakeCallCoordinator());
    bloc10.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc10.state, isA<SpeedNetworkingInCall>());
    expect((bloc10.state as SpeedNetworkingInCall).secondsRemaining, 600);

    // Server sync reports call expired while app was backgrounded
    repo10.heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
          activeAttendeesCount: 4,
          peersInMeetingsCount: 2,
          hasActiveMatch: false,
          lastHeartbeatAt: DateTime.now().toIso8601String(),
          match: _match(
            channelId: 'ch_10m',
            peer: peerB,
            matchStatus: 'completed',
            roundDurationSeconds: 600,
            remainingSeconds: 0,
          ),
        );
    bloc10.add(const AppLifecycleResumed());
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(bloc10.state, isA<SpeedNetworkingRoundFinished>());
    await bloc10.close();
  });

  test(
      'LeaveSession pops immediately and ViewSummary opens summary without waiting for countdown',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(
        channelId: 'ch_leave',
        peer: peerB,
        matchStatus: 'in_call',
        bothAccepted: true,
        roundDurationSeconds: 600,
        remainingSeconds: 590,
      ),
    )..summaryBuilder = () async => SpeedNetworkingSummaryEntity(
          completed: true,
          hasMetAllPeers: false,
          message: 'Backend Summary Loaded',
          totalRounds: 1,
          roundsCompleted: 1,
          totalInteractionsCount: 1,
          interactedPeers: [peerB],
        );

    // 1. Leave Session immediately -> SpeedNetworkingMeetingLeft
    final bloc1 = _buildBloc(repo, _FakeCallCoordinator());
    bloc1.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc1.state, isA<SpeedNetworkingInCall>());

    bloc1.add(const LeaveSpeedNetworkingSession(showSummary: false));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repo.leaveCalls, 1);
    expect(bloc1.state, isA<SpeedNetworkingMeetingLeft>());
    await bloc1.close();

    // 2. View Summary immediately -> SpeedNetworkingCompleted with backend summary
    final bloc2 = _buildBloc(repo, _FakeCallCoordinator());
    bloc2.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    bloc2.add(const LeaveSpeedNetworkingSession(showSummary: true));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(repo.leaveCalls, 2);
    expect(bloc2.state, isA<SpeedNetworkingCompleted>());
    final completed = bloc2.state as SpeedNetworkingCompleted;
    expect(completed.message, 'Backend Summary Loaded');
    expect(completed.interactedPeers.map((p) => p.id), contains('peer_b'));
    await bloc2.close();
  });

  testWidgets('Waiting view handles 0 peers and 1 peer grammar cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpeedNetworkingWaitingView(
            attendeesCount: 0,
            peersInMeetingsCount: 0,
            availablePeersCount: 0,
            message:
                "We're looking for an available peer so you can continue building meaningful connections.",
            onLeave: () {},
          ),
        ),
      ),
    );
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Peers are currently in meetings'), findsOneWidget);
    expect(find.text('0 available now'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpeedNetworkingWaitingView(
            attendeesCount: 1,
            peersInMeetingsCount: 1,
            message:
                "We're looking for an available peer so you can continue building meaningful connections.",
            onLeave: () {},
          ),
        ),
      ),
    );
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Peer is currently in a meeting'), findsOneWidget);
  });

  testWidgets(
      'SpeedNetworkingLeaveBottomSheet shows Leave Event, View Summary, and Close and returns chosen action',
      (tester) async {
    SpeedNetworkingLeaveAction? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await SpeedNetworkingLeaveBottomSheet.show(context);
              },
              child: const Text('Open Leave'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Leave'));
    await tester.pumpAndSettle();

    expect(find.text('Leave Event'), findsOneWidget);
    expect(find.text('View Summary'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    await tester.tap(find.text('View Summary'));
    await tester.pumpAndSettle();
    expect(result, SpeedNetworkingLeaveAction.viewSummary);

    await tester.tap(find.text('Open Leave'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(result, SpeedNetworkingLeaveAction.close);
  });

  testWidgets('SpeedNetworkingNextPeerView renders Find Your Next Peer and no-peers state',
      (tester) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SpeedNetworkingNextPeerView(
          reason: NextPeerRequiredReason.skipped,
          previousPeerName: 'Riya',
          onFindNextPeer: () => pressed = true,
          onOpenBlockedPeers: () {},
          onLeave: () {},
        ),
      ),
    );

    expect(find.text('Find Your Next Peer'), findsOneWidget);
    expect(
      find.text("We're finding another suitable peer for you."),
      findsOneWidget,
    );
    expect(find.text('Find Next Peer'), findsOneWidget);

    await tester.tap(find.text('Find Next Peer'));
    await tester.pump();
    expect(pressed, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: SpeedNetworkingNextPeerView(
          reason: NextPeerRequiredReason.noPeersAvailable,
          noPeersAvailable: true,
          onFindNextPeer: () {},
          onOpenBlockedPeers: () {},
          onLeave: () {},
        ),
      ),
    );
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.textContaining('No suitable peers'), findsOneWidget);
  });

  test(
      'Heartbeat enters InCall on backend preview-timeout auto-connect even if user did not tap Continue',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_hb_auto', peer: peerB),
    )..heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
          activeAttendeesCount: 4,
          peersInMeetingsCount: 2,
          hasActiveMatch: true,
          lastHeartbeatAt: DateTime.now().toIso8601String(),
          match: _match(
            channelId: 'ch_hb_auto',
            peer: peerB,
            matchStatus: 'in_call',
            myDecision: 'accepted',
            peerDecision: 'accepted',
            bothAccepted: true,
          ),
        );
    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).isAcceptedByMe, isFalse);

    bloc.add(const HeartbeatTriggered());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingInCall>());
    expect(coordinator.joinedChannels, ['ch_hb_auto']);

    await bloc.close();
  });

  test(
      'Recycled skipped peer (isRecycledSkip: true) is allowed by client while blocked peers remain permanently excluded',
      () async {
    final peerB = _peer('peer_b', 'Peer B');
    var calls = 0;
    final repo = _FakeSpeedNetworkingRepository(
      joinResult: _match(channelId: 'ch_1', peer: peerB),
    )..nextMatchBuilder = () {
        calls++;
        if (calls == 1) {
          // Non-recycled duplicate skip -> excluded
          return _match(
            channelId: 'ch_dup',
            peer: peerB,
            isRecycledSkip: false,
          );
        }
        // Backend explicitly recycles peerB under max_skip_limit
        return _match(
          channelId: 'ch_recycled',
          peer: peerB,
          isRecycledSkip: true,
          skipCount: 1,
          maxSkipLimit: 2,
        );
      };

    final coordinator = _FakeCallCoordinator();
    final bloc = _buildBloc(repo, coordinator);

    bloc.add(const JoinSpeedNetworkingSession('ev_1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Skip Peer B -> goes to Find Next Peer
    bloc.add(const DeclineMatchedPeer());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());

    // Non-recycled Peer B is rejected
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingNextPeerRequired>());
    expect(
      (bloc.state as SpeedNetworkingNextPeerRequired).noPeersAvailable,
      isTrue,
    );

    // Explicitly recycled Peer B (isRecycledSkip: true) is accepted
    bloc.add(const NextMatchRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<SpeedNetworkingMatchPreview>());
    expect((bloc.state as SpeedNetworkingMatchPreview).peer.id, 'peer_b');

    await bloc.close();
  });

  test(
      'SpeedNetworkingMatchModel & SpeedNetworkingHeartbeatModel parse skip limits and is_paused fields',
      () {
    final matchModel = SpeedNetworkingMatchModel.fromJson({
      'event_id': 'ev_1',
      'channel_id': 'ch_9',
      'is_recycled_skip': true,
      'skip_count': 2,
      'max_skip_limit': 3,
      'next_step': 'next_peer_required',
      'is_paused': true,
    });
    expect(matchModel.isRecycledSkip, isTrue);
    expect(matchModel.skipCount, 2);
    expect(matchModel.maxSkipLimit, 3);
    expect(matchModel.nextStep, 'next_peer_required');
    expect(matchModel.isPaused, isTrue);

    final hbModel = SpeedNetworkingHeartbeatModel.fromJson({
      'active_attendees_count': 5,
      'peers_in_meetings_count': 2,
      'available_peers_count': 3,
      'is_paused': true,
    });
    expect(hbModel.isPaused, isTrue);
    expect(hbModel.peersInMeetingsCount, 2);
    expect(hbModel.availablePeersCount, 3);
  });

  testWidgets('Waiting view shows host paused banner when isPaused is true',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpeedNetworkingWaitingView(
            attendeesCount: 4,
            peersInMeetingsCount: 2,
            isPaused: true,
            message:
                "We're looking for an available peer so you can continue building meaningful connections.",
            onLeave: () {},
          ),
        ),
      ),
    );

    expect(
      find.text('Event paused by host — matchmaking will resume shortly'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

class _InMemoryCacheStore implements CacheStore {
  final Map<String, Map<String, dynamic>> _boxes = {};

  @override
  Future<void> clear(String boxName) async => _boxes.remove(boxName);

  @override
  Future<void> delete(String boxName, String key) async =>
      _boxes[boxName]?.remove(key);

  @override
  Future<T?> get<T>(String boxName, String key) async =>
      _boxes[boxName]?[key] as T?;

  @override
  Future<Map<String, dynamic>> getAll(String boxName) async =>
      Map<String, dynamic>.from(_boxes[boxName] ?? const {});

  @override
  Future<bool> has(String boxName, String key) async =>
      _boxes[boxName]?.containsKey(key) ?? false;

  @override
  Future<void> init() async {}

  @override
  Future<void> set(String boxName, String key, dynamic value) async {
    _boxes.putIfAbsent(boxName, () => {})[key] = value;
  }

  @override
  Future<void> setWithExpiry(
    String boxName,
    String key,
    dynamic value, {
    required Duration ttl,
  }) async =>
      set(boxName, key, value);
}

class _FakeSpeedNetworkingHttpAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    Map<String, dynamic> body = {'success': true, 'data': {}};

    if (path.endsWith('/join')) {
      body = {
        'status': 'success',
        'data': {
          'event_id': 'ev_skip_test',
          'title': 'Founders Collaboration',
          'channel_id': 'ch_skip',
          'match_status': 'preview',
          'both_accepted': false,
          'peer': {'id': 'peer_skipped', 'name': 'Skipped Peer'},
          'interacted_peers': [
            {'id': 'peer_skipped', 'name': 'Skipped Peer'},
          ],
        },
      };
    } else if (path.endsWith('/match-action')) {
      final data = options.data is Map ? options.data as Map : const {};
      final action = data['action']?.toString();
      final pid = data['peer_id']?.toString();
      if (action == 'skip') {
        body = {
          'status': 'success',
          'data': {
            'event_id': 'ev_skip_test',
            'channel_id': 'ch_skip',
            'match_status': 'skipped',
            'both_accepted': false,
            'peer': {'id': pid, 'name': 'Skipped Peer'},
            'interacted_peers': [
              {'id': 'peer_skipped', 'name': 'Skipped Peer'},
            ],
          },
        };
      } else {
        body = {
          'status': 'success',
          'data': {
            'event_id': 'ev_skip_test',
            'channel_id': 'ch_conn',
            'match_status': 'connected',
            'both_accepted': true,
            'peer': {'id': pid, 'name': 'Connected Peer'},
          },
        };
      }
    } else if (path.endsWith('/summary')) {
      body = {
        'status': 'success',
        'data': {
          'completed': true,
          'rounds_completed': 2,
          'total_interactions_count': 2,
          'interacted_peers': [
            {'id': 'peer_skipped', 'name': 'Skipped Peer'},
            {'id': 'peer_connected', 'name': 'Connected Peer'},
          ],
        },
      };
    } else if (path.endsWith('/history')) {
      body = {
        'status': 'success',
        'data': [
          {
            'id': 'ev_skip_test',
            'event_id': 'ev_skip_test',
            'title': 'Founders Collaboration',
            'interacted_peers': [
              {'id': 'peer_skipped', 'name': 'Skipped Peer'},
              {'id': 'peer_connected', 'name': 'Connected Peer'},
            ],
          },
          {
            'id': 'ev_only_skipped',
            'event_id': 'ev_only_skipped',
            'title': 'Only Skipped Event',
            'interacted_peers': [
              {'id': 'peer_s2', 'name': 'Declined Peer', 'status': 'skipped'},
            ],
          },
        ],
      };
    }

    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _FakePeersRepository implements PeersRepository {
  final ProfileEntity profile;
  final List<String> requestedConnectionIds = [];
  final List<String> followedUserIds = [];
  final List<String> unfollowedUserIds = [];

  _FakePeersRepository({required this.profile});

  @override
  Future<ProfileEntity> getMemberProfile(String memberId) async => profile;

  @override
  Future<void> sendConnectionRequest(String memberId) async =>
      requestedConnectionIds.add(memberId);

  @override
  Future<void> followUser(String userId) async => followedUserIds.add(userId);

  @override
  Future<void> unfollowUser(String userId) async =>
      unfollowedUserIds.add(userId);

  @override
  Future<void> acceptConnectionRequest(String requesterId) async {}

  @override
  Future<bool> blockPeer(String peerId, {String reason = 'Spam messages'}) async =>
      true;

  @override
  Future<void> cancelSentConnectionRequest(String requestId) async {}

  @override
  Future<void> declineConnectionRequest(String memberId) async {}

  @override
  Future<List<PeerEntity>> getAllPeers({
    int page = 1,
    int limit = 20,
    String? search,
    String? sort,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> getBlockedPeers() async => const [];

  @override
  Future<BookmarkedPeersResult> getBookmarkedPeers({
    int page = 1,
    int limit = 15,
  }) async =>
      const BookmarkedPeersResult(
        peers: [],
        total: 0,
        currentPage: 1,
        lastPage: 1,
      );

  @override
  Future<List<PeerEntity>> getCachedAllPeers() async => const [];

  @override
  Future<List<PeerEntity>> getCachedBookmarkedPeers() async => const [];

  @override
  Future<List<PeerRequestEntity>> getCachedConnectionRequests() async =>
      const [];

  @override
  Future<List<MatchPeerEntity>> getCachedMatches() async => const [];

  @override
  Future<List<PeerEntity>> getCachedMyConnections() async => const [];

  @override
  Future<List<GeoPeerEntity>> getCachedNearbyPeers() async => const [];

  @override
  Future<List<PeerRequestEntity>> getCachedSentConnectionRequests() async =>
      const [];

  @override
  Future<List<PeerRequestEntity>> getConnectionRequests({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<List<MatchPeerEntity>> getMatchPeers() async => const [];

  @override
  Future<List<IntroducedPeerEntity>> getMemberIntroducedPeers(
    String memberId,
  ) async =>
      const [];

  @override
  Future<List<TimelineItemEntity>> getMemberPosts(
    String memberId, {
    int page = 1,
  }) async =>
      const [];

  @override
  Future<List<PeerEntity>> getMyConnections({
    int page = 1,
    int limit = 20,
    String? search,
  }) async =>
      const [];

  @override
  Future<List<GeoPeerEntity>> getNearbyPeers({
    int page = 1,
    int limit = 20,
    double? radiusKm,
    double? latitude,
    double? longitude,
  }) async =>
      const [];

  @override
  Future<List<BadgeDetailEntity>> getPeerBadges(String peerId) async =>
      const [];

  @override
  Future<bool> getPeerBlockStatus(String peerId) async => false;

  @override
  Future<String> getPeerNote(String peerId) async => '';

  @override
  Future<void> savePeerNote(String peerId, String note) async {}

  @override
  Future<List<PeerRequestEntity>> getSentConnectionRequests({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<void> removeConnection(String memberId) async {}

  @override
  Future<void> togglePeerBookmark(
    String memberId,
    bool isCurrentlyBookmarked,
  ) async {}

  @override
  Future<bool> unblockPeer(String peerId) async => true;
}
