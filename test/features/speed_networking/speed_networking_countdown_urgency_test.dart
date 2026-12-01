import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/speed_networking/domain/entities/speed_networking_history_page_entity.dart';
import 'package:unity_app/core/services/agora_rtc_service.dart';
import 'package:unity_app/core/theme/app_color.dart';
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
import 'package:unity_app/features/speed_networking/domain/usecases/send_speed_networking_heartbeat_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/submit_speed_networking_match_action_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/unblock_speed_networking_peer_usecase.dart';
import 'package:unity_app/features/speed_networking/domain/usecases/verify_speed_networking_payment_usecase.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_bloc.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_call_coordinator.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_event.dart';
import 'package:unity_app/features/speed_networking/presentation/bloc/speed_networking_state.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_call_controls.dart';
import 'package:unity_app/features/speed_networking/presentation/widgets/speed_networking_call_top_bar.dart';

PeerProfileEntity _peer(String id, String name) => PeerProfileEntity(
      id: id,
      name: name,
      designation: 'Founder',
      company: 'Peers Global',
      avatarUrl: '',
      city: 'Ahmedabad',
      bio: 'Building products',
      industry: 'Tech',
      skills: const ['SaaS'],
      connectionStatus: 'none',
    );

SpeedNetworkingMatchEntity _match({
  required String channelId,
  required PeerProfileEntity peer,
  required int remainingSeconds,
  DateTime? callExpiresAt,
  DateTime? serverTime,
}) =>
    SpeedNetworkingMatchEntity(
      eventId: 'ev_1',
      title: 'Speed Networking',
      currentRound: 1,
      totalRounds: 5,
      roundDurationSeconds: 180,
      breakDurationSeconds: 20,
      remainingSeconds: remainingSeconds,
      channelId: channelId,
      agoraToken: 'tok_$channelId',
      isBreakRound: false,
      isWaiting: false,
      hasMetAllPeers: false,
      completed: false,
      peer: peer,
      matchId: 'match_$channelId',
      matchStatus: 'in_call',
      myDecision: 'accepted',
      peerDecision: 'accepted',
      bothAccepted: true,
      previewDurationSeconds: 15,
      callExpiresAt: callExpiresAt,
      serverTime: serverTime,
    );

class _FakeCallCoordinator extends SpeedNetworkingCallCoordinator {
  _FakeCallCoordinator() : super(AgoraRtcService());

  void Function(int uid)? userJoinedCallback;
  void Function(int uid, bool muted)? remoteAudioMutedCallback;
  bool leaveCalled = false;

  @override
  Future<void> init({
    String? appId,
    required void Function(int uid) onUserJoined,
    required void Function() onUserLeft,
    required void Function(int uid, bool muted) onRemoteVideoMuted,
    void Function(int uid, bool muted)? onRemoteAudioMuted,
  }) async {
    userJoinedCallback = onUserJoined;
    remoteAudioMutedCallback = onRemoteAudioMuted;
  }

  @override
  Future<void> join(String channelId, String token) async {}

  @override
  Future<void> leave() async {
    leaveCalled = true;
  }

  @override
  void dispose() {}
}

class _FakeRepo implements SpeedNetworkingRepository {
  SpeedNetworkingMatchEntity joinResult;
  SpeedNetworkingHeartbeatEntity Function(String? userStatus)? heartbeatBuilder;

  _FakeRepo({required this.joinResult});

  @override
  Future<SpeedNetworkingMatchEntity> joinEvent(String eventId) async =>
      joinResult;

  @override
  Future<SpeedNetworkingHeartbeatEntity> sendHeartbeat(
    String eventId, {
    String? userStatus,
    int? breakRemainingSeconds,
  }) async {
    if (heartbeatBuilder != null) return heartbeatBuilder!(userStatus);
    return SpeedNetworkingHeartbeatEntity(
      activeAttendeesCount: 4,
      hasActiveMatch: true,
      lastHeartbeatAt: DateTime.now().toIso8601String(),
      match: joinResult,
    );
  }

  @override
  Future<SpeedNetworkingEventEntity?> getActiveEvent() async => null;

  @override
  Future<SpeedNetworkingEventEntity?> getEventDetails(String eventId) async =>
      null;

  @override
  Future<SpeedNetworkingMatchEntity> getNextMatch(String eventId) async =>
      joinResult;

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
    if (action == 'extend') {
      return joinResult.copyWith(
        remainingSeconds: joinResult.remainingSeconds + 60,
        callExpiresAt: DateTime.now().toUtc().add(const Duration(seconds: 75)),
        extensionUsed: true,
        canExtend: false,
      );
    }
    return null;
  }

  @override
  Future<List<PeerProfileEntity>> getBlockedPeers() async => const [];

  @override
  Future<void> blockPeer({
    required String peerId,
    String? eventId,
    String? reason,
    PeerProfileEntity? peerProfile,
  }) async {}

  @override
  Future<void> unblockPeer(String peerId) async {}

  @override
  Future<void> leaveEvent(String eventId) async {}

  @override
  Future<SpeedNetworkingSummaryEntity> getSummary(String eventId) async =>
      const SpeedNetworkingSummaryEntity(
        completed: true,
        hasMetAllPeers: false,
        message: 'Done',
        totalRounds: 1,
        roundsCompleted: 1,
        totalInteractionsCount: 1,
        interactedPeers: [],
      );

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
  }) async {}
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

  group('Countdown urgency state mapping', () {
    test('maps remaining seconds to normal, warning, critical, and expired', () {
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(31),
        CountdownUrgencyState.normal,
      );
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(30),
        CountdownUrgencyState.warning,
      );
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(11),
        CountdownUrgencyState.warning,
      );
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(10),
        CountdownUrgencyState.critical,
      );
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(1),
        CountdownUrgencyState.critical,
      );
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(0),
        CountdownUrgencyState.expired,
      );
      expect(
        SpeedNetworkingCallTopBar.resolveUrgencyState(-2),
        CountdownUrgencyState.expired,
      );
    });
  });

  group('SpeedNetworkingCallTopBar countdown visual transitions', () {
    Widget buildTopBar(int seconds) => MaterialApp(
          home: Scaffold(
            body: SpeedNetworkingCallTopBar(
              currentRound: 1,
              totalRounds: 5,
              secondsRemaining: seconds,
              onLeave: () {},
            ),
          ),
        );

    Text getCountdownText(WidgetTester tester) => tester.widget<Text>(
          find.byKey(const ValueKey('speed_call_countdown_text')),
        );

    Container getCountdownContainer(WidgetTester tester) =>
        tester.widget<Container>(
          find.byKey(const ValueKey('speed_call_countdown_pill')),
        );

    testWidgets(
      'transitions across Normal -> Warning (30s) -> Critical (10..1s) -> Normal after extension -> Expired (0s)',
      (tester) async {
        // 1. State 1: Normal (> 30s)
        await tester.pumpWidget(buildTopBar(45));
        expect(find.text('00:45'), findsOneWidget);
        expect(getCountdownText(tester).style?.color, AppColor.white);
        expect(getCountdownText(tester).style?.fontSize, 13);
        expect(
          (getCountdownContainer(tester).decoration as BoxDecoration).boxShadow,
          isNull,
        );

        // 2. State 2: Warning (reaches 30s -> red text + subtle warning surface/border/pulse)
        await tester.pumpWidget(buildTopBar(30));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('00:30'), findsOneWidget);
        expect(getCountdownText(tester).style?.color, const Color(0xFFFF6B6B));
        expect(
          (getCountdownContainer(tester).decoration as BoxDecoration).boxShadow,
          isNotNull,
        );

        // Still warning at 11s
        await tester.pumpWidget(buildTopBar(11));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('00:11'), findsOneWidget);
        expect(getCountdownText(tester).style?.color, const Color(0xFFFF6B6B));

        // 3. State 3: Critical final countdown (10..1s -> stronger red highlight & larger digits)
        for (int sec = 10; sec >= 1; sec--) {
          await tester.pumpWidget(buildTopBar(sec));
          await tester.pump(const Duration(milliseconds: 100));
          final expectedLabel = '00:${sec.toString().padLeft(2, '0')}';
          expect(find.text(expectedLabel), findsOneWidget);
          expect(getCountdownText(tester).style?.fontSize, 15);
          expect(getCountdownText(tester).style?.color, AppColor.white);
          final dec =
              getCountdownContainer(tester).decoration as BoxDecoration;
          expect(dec.color, const Color(0xFFD92D20).withValues(alpha: 0.94));
          expect(dec.boxShadow, isNotNull);
        }

        // 4. Scenario B/C: Extension at 5s -> jumps to 65s -> immediately returns to normal
        await tester.pumpWidget(buildTopBar(65));
        await tester.pump();
        expect(find.text('01:05'), findsOneWidget);
        expect(getCountdownText(tester).style?.fontSize, 13);
        expect(
          (getCountdownContainer(tester).decoration as BoxDecoration).boxShadow,
          isNull,
        );

        // 5. State 4: Expired (0s) stops animations cleanly & disposes with no active timers
        await tester.pumpWidget(buildTopBar(0));
        await tester.pump();
        expect(find.text('00:00'), findsOneWidget);
        expect(
          (getCountdownContainer(tester).decoration as BoxDecoration).boxShadow,
          isNull,
        );
      },
    );
  });

  group('SpeedNetworkingCallControls Extend +1 Min interaction', () {
    testWidgets(
      'remains functional at 30s and 8s, shows cooldown when disabled, and hides at 0s',
      (tester) async {
        int extendCalls = 0;

        Future<void> pumpControls({
          required int secondsRemaining,
          bool canExtend = true,
          int cooldownSeconds = 0,
        }) =>
            tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: SpeedNetworkingCallControls(
                    isMicMuted: false,
                    isVideoDisabled: false,
                    secondsRemaining: secondsRemaining,
                    showExtendButton: true,
                    canExtend: canExtend,
                    extendCooldownSeconds: cooldownSeconds,
                    onToggleMic: () {},
                    onToggleVideo: () {},
                    onSwitchCamera: () {},
                    onNextPeer: () {},
                    onExtend: () => extendCalls++,
                  ),
                ),
              ),
            );

        // Enabled at 30s (Scenario A/Warning)
        await pumpControls(secondsRemaining: 30);
        await tester.tap(find.byKey(const ValueKey('speed_call_extend_button')));
        expect(extendCalls, 1);

        // Enabled at 8s (Scenario B/Critical)
        await pumpControls(secondsRemaining: 8);
        await tester.tap(find.byKey(const ValueKey('speed_call_extend_button')));
        expect(extendCalls, 2);

        // Scenario D: Visible but disabled during cooldown
        await pumpControls(
          secondsRemaining: 10,
          canExtend: false,
          cooldownSeconds: 15,
        );
        expect(find.text('Extend (15s)'), findsOneWidget);
        final cooldownBtn = tester.widget<OutlinedButton>(
          find.byKey(const ValueKey('speed_call_extend_button')),
        );
        expect(cooldownBtn.onPressed, isNull);

        // State 4: Hidden when expired (0s)
        await pumpControls(secondsRemaining: 0);
        expect(
          find.byKey(const ValueKey('speed_call_extend_button')),
          findsNothing,
        );
      },
    );
  });

  group('SpeedNetworkingBloc countdown sync & stale guard', () {
    test(
      'ignores stale earlier callExpiresAt and immediately updates on partner extension',
      () async {
        final now = DateTime.now();
        final initialExpiry = now.add(const Duration(seconds: 15));
        final repo = _FakeRepo(
          joinResult: _match(
            channelId: 'ch_1',
            peer: _peer('p_1', 'Chirag'),
            remainingSeconds: 15,
            callExpiresAt: initialExpiry,
            serverTime: now,
          ),
        );
        final bloc = SpeedNetworkingBloc(
          joinUseCase: JoinSpeedNetworkingUseCase(repo),
          heartbeatUseCase: SendSpeedNetworkingHeartbeatUseCase(repo),
          nextMatchUseCase: GetNextSpeedNetworkingMatchUseCase(repo),
          leaveUseCase: LeaveSpeedNetworkingUseCase(repo),
          verifyPaymentUseCase: VerifySpeedNetworkingPaymentUseCase(repo),
          getSummaryUseCase: GetSpeedNetworkingSummaryUseCase(repo),
          submitMatchActionUseCase: SubmitSpeedNetworkingMatchActionUseCase(repo),
          getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
          blockSpeedNetworkingPeerUseCase:
              BlockSpeedNetworkingPeerUseCase(repo),
          unblockSpeedNetworkingPeerUseCase:
              UnblockSpeedNetworkingPeerUseCase(repo),
          getEventDetailsUseCase: GetSpeedNetworkingEventDetailsUseCase(repo),
          coordinator: _FakeCallCoordinator(),
        );

        bloc.add(const JoinSpeedNetworkingSession('ev_1'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(bloc.state, isA<SpeedNetworkingInCall>());
        final inCallStart = bloc.state as SpeedNetworkingInCall;
        expect(inCallStart.secondsRemaining, inInclusiveRange(13, 15));

        // 1. Stale heartbeat with an EARLIER callExpiresAt must not revert countdown
        repo.heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
              activeAttendeesCount: 4,
              hasActiveMatch: true,
              lastHeartbeatAt: DateTime.now().toIso8601String(),
              match: _match(
                channelId: 'ch_1',
                peer: _peer('p_1', 'Chirag'),
                remainingSeconds: 5,
                callExpiresAt: initialExpiry.subtract(const Duration(seconds: 10)),
                serverTime: DateTime.now(),
              ),
            );
        bloc.add(const InCallSyncTriggered());
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(
          (bloc.state as SpeedNetworkingInCall).secondsRemaining,
          greaterThanOrEqualTo(12),
        );

        // 2. Partner extension adds 60s -> countdown jumps > 30s immediately
        final extendedExpiry = DateTime.now().add(const Duration(seconds: 75));
        repo.heartbeatBuilder = (_) => SpeedNetworkingHeartbeatEntity(
              activeAttendeesCount: 4,
              hasActiveMatch: true,
              lastHeartbeatAt: DateTime.now().toIso8601String(),
              match: _match(
                channelId: 'ch_1',
                peer: _peer('p_1', 'Chirag'),
                remainingSeconds: 75,
                callExpiresAt: extendedExpiry,
                serverTime: DateTime.now(),
              ),
            );
        bloc.add(const InCallSyncTriggered());
        await Future<void>.delayed(const Duration(milliseconds: 30));
        final afterExtend = bloc.state as SpeedNetworkingInCall;
        expect(afterExtend.secondsRemaining, greaterThan(30));

        await bloc.close();
      },
    );

    test(
      'ExtendCallRequested preserves remoteUid and does not leave Agora RTC channel',
      () async {
        final now = DateTime.now();
        final initialExpiry = now.add(const Duration(seconds: 20));
        final coordinator = _FakeCallCoordinator();
        final repo = _FakeRepo(
          joinResult: _match(
            channelId: 'ch_1',
            peer: _peer('p_1', 'Chirag'),
            remainingSeconds: 20,
            callExpiresAt: initialExpiry,
            serverTime: now,
          ),
        );
        final bloc = SpeedNetworkingBloc(
          joinUseCase: JoinSpeedNetworkingUseCase(repo),
          heartbeatUseCase: SendSpeedNetworkingHeartbeatUseCase(repo),
          nextMatchUseCase: GetNextSpeedNetworkingMatchUseCase(repo),
          leaveUseCase: LeaveSpeedNetworkingUseCase(repo),
          verifyPaymentUseCase: VerifySpeedNetworkingPaymentUseCase(repo),
          getSummaryUseCase: GetSpeedNetworkingSummaryUseCase(repo),
          submitMatchActionUseCase: SubmitSpeedNetworkingMatchActionUseCase(repo),
          getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
          blockSpeedNetworkingPeerUseCase:
              BlockSpeedNetworkingPeerUseCase(repo),
          unblockSpeedNetworkingPeerUseCase:
              UnblockSpeedNetworkingPeerUseCase(repo),
          getEventDetailsUseCase: GetSpeedNetworkingEventDetailsUseCase(repo),
          coordinator: coordinator,
        );

        bloc.add(const JoinSpeedNetworkingSession('ev_1'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(bloc.state, isA<SpeedNetworkingInCall>());

        // Simulate remote user joining Agora RTC
        coordinator.userJoinedCallback?.call(9999);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        var inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.remoteUid, 9999);

        // Tap Extend
        bloc.add(const ExtendCallRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));

        inCall = bloc.state as SpeedNetworkingInCall;
        // Verify remoteUid is STILL 9999 and NOT null ("Connecting with peer...")
        expect(inCall.remoteUid, 9999);
        // Verify leave was never called on Agora RTC
        expect(coordinator.leaveCalled, isFalse);
        // Verify countdown has been extended
        expect(inCall.secondsRemaining, greaterThan(30));

        await bloc.close();
      },
    );

    test('SpeedNetworkingMatchModel and HeartbeatModel parse non-timezone timestamps as UTC', () {
      final matchJson = {
        'event_id': 'ev_1',
        'title': 'Test Meet',
        'current_round': 1,
        'total_rounds': 5,
        'channel_id': 'ch_test',
        'call_expires_at': '2026-11-30 11:30:00',
        'server_time': '2026-11-30T11:29:45',
      };
      final match = SpeedNetworkingMatchModel.fromJson(matchJson);
      expect(match.callExpiresAt, isNotNull);
      expect(match.callExpiresAt!.isUtc, isTrue);
      expect(match.callExpiresAt!.hour, 11);
      expect(match.callExpiresAt!.minute, 30);

      final heartbeatJson = {
        'active_attendees_count': 2,
        'has_active_match': true,
        'server_time': '2026-11-30 11:29:45',
        'match': matchJson,
      };
      final heartbeat = SpeedNetworkingHeartbeatModel.fromJson(heartbeatJson);
      expect(heartbeat.serverTime, isNotNull);
      expect(heartbeat.serverTime!.isUtc, isTrue);
      expect(heartbeat.serverTime!.hour, 11);
      expect(heartbeat.serverTime!.minute, 29);
      expect(heartbeat.match?.callExpiresAt!.isUtc, isTrue);
    });

    test(
      'ExtendCallRequested allows multiple consecutive extensions without lock-out',
      () async {
        final now = DateTime.now();
        final initialExpiry = now.add(const Duration(seconds: 25));
        final coordinator = _FakeCallCoordinator();
        final repo = _FakeRepo(
          joinResult: _match(
            channelId: 'ch_multi',
            peer: _peer('p_2', 'Rahul'),
            remainingSeconds: 25,
            callExpiresAt: initialExpiry,
            serverTime: now,
          ),
        );
        final bloc = SpeedNetworkingBloc(
          joinUseCase: JoinSpeedNetworkingUseCase(repo),
          heartbeatUseCase: SendSpeedNetworkingHeartbeatUseCase(repo),
          nextMatchUseCase: GetNextSpeedNetworkingMatchUseCase(repo),
          leaveUseCase: LeaveSpeedNetworkingUseCase(repo),
          verifyPaymentUseCase: VerifySpeedNetworkingPaymentUseCase(repo),
          getSummaryUseCase: GetSpeedNetworkingSummaryUseCase(repo),
          submitMatchActionUseCase: SubmitSpeedNetworkingMatchActionUseCase(repo),
          getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
          blockSpeedNetworkingPeerUseCase:
              BlockSpeedNetworkingPeerUseCase(repo),
          unblockSpeedNetworkingPeerUseCase:
              UnblockSpeedNetworkingPeerUseCase(repo),
          getEventDetailsUseCase: GetSpeedNetworkingEventDetailsUseCase(repo),
          coordinator: coordinator,
        );

        bloc.add(const JoinSpeedNetworkingSession('ev_1'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(bloc.state, isA<SpeedNetworkingInCall>());

        // 1. First extension
        bloc.add(const ExtendCallRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        var inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.canExtend, isTrue);
        expect(inCall.secondsRemaining, greaterThan(60));
        final firstExtendedTime = inCall.secondsRemaining;

        // Simulate cooldown elapsing
        for (int i = 0; i < 5; i++) {
          bloc.add(const CallTimerTicked());
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
        inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.extendCooldownSeconds, 0);
        expect(inCall.canExtend, isTrue);

        // 2. Second extension - MUST SUCCEED (not locked out!)
        bloc.add(const ExtendCallRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.canExtend, isTrue);
        expect(inCall.secondsRemaining, greaterThan(firstExtendedTime - 5));

        // Simulate cooldown elapsing again
        for (int i = 0; i < 5; i++) {
          bloc.add(const CallTimerTicked());
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));

        // 3. Third extension - MUST ALSO SUCCEED!
        final secondExtendedTime = inCall.secondsRemaining;
        bloc.add(const ExtendCallRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.canExtend, isTrue);
        expect(inCall.secondsRemaining, greaterThan(secondExtendedTime - 5));

        expect(coordinator.leaveCalled, isFalse);
        await bloc.close();
      },
    );

    test(
      'RemoteAudioMutedChanged updates isRemoteAudioMuted in SpeedNetworkingInCall state',
      () async {
        final now = DateTime.now();
        final initialExpiry = now.add(const Duration(seconds: 45));
        final coordinator = _FakeCallCoordinator();
        final repo = _FakeRepo(
          joinResult: _match(
            channelId: 'ch_audio_mute',
            peer: _peer('p_3', 'Priya'),
            remainingSeconds: 45,
            callExpiresAt: initialExpiry,
            serverTime: now,
          ),
        );
        final bloc = SpeedNetworkingBloc(
          joinUseCase: JoinSpeedNetworkingUseCase(repo),
          heartbeatUseCase: SendSpeedNetworkingHeartbeatUseCase(repo),
          nextMatchUseCase: GetNextSpeedNetworkingMatchUseCase(repo),
          leaveUseCase: LeaveSpeedNetworkingUseCase(repo),
          verifyPaymentUseCase: VerifySpeedNetworkingPaymentUseCase(repo),
          getSummaryUseCase: GetSpeedNetworkingSummaryUseCase(repo),
          submitMatchActionUseCase: SubmitSpeedNetworkingMatchActionUseCase(repo),
          getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
          blockSpeedNetworkingPeerUseCase:
              BlockSpeedNetworkingPeerUseCase(repo),
          unblockSpeedNetworkingPeerUseCase:
              UnblockSpeedNetworkingPeerUseCase(repo),
          getEventDetailsUseCase: GetSpeedNetworkingEventDetailsUseCase(repo),
          coordinator: coordinator,
        );

        bloc.add(const JoinSpeedNetworkingSession('ev_1'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(bloc.state, isA<SpeedNetworkingInCall>());

        var inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.isRemoteAudioMuted, isFalse);

        // Remote peer mutes mic
        coordinator.remoteAudioMutedCallback?.call(8888, true);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.isRemoteAudioMuted, isTrue);

        // Remote peer unmutes mic
        coordinator.remoteAudioMutedCallback?.call(8888, false);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.isRemoteAudioMuted, isFalse);

        await bloc.close();
      },
    );

    test(
      'Extend button disappears and canExtend becomes false when admin maxExtendLimit is reached',
      () async {
        final now = DateTime.now();
        final initialExpiry = now.add(const Duration(seconds: 25));
        final coordinator = _FakeCallCoordinator();
        final repo = _FakeRepo(
          joinResult: _match(
            channelId: 'ch_admin_limit',
            peer: _peer('p_4', 'Vikram'),
            remainingSeconds: 25,
            callExpiresAt: initialExpiry,
            serverTime: now,
          ).copyWith(
            maxExtendLimit: 2,
            extendCount: 0,
            canExtend: true,
          ),
        );
        final bloc = SpeedNetworkingBloc(
          joinUseCase: JoinSpeedNetworkingUseCase(repo),
          heartbeatUseCase: SendSpeedNetworkingHeartbeatUseCase(repo),
          nextMatchUseCase: GetNextSpeedNetworkingMatchUseCase(repo),
          leaveUseCase: LeaveSpeedNetworkingUseCase(repo),
          verifyPaymentUseCase: VerifySpeedNetworkingPaymentUseCase(repo),
          getSummaryUseCase: GetSpeedNetworkingSummaryUseCase(repo),
          submitMatchActionUseCase: SubmitSpeedNetworkingMatchActionUseCase(repo),
          getBlockedPeersUseCase: GetSpeedNetworkingBlockedPeersUseCase(repo),
          blockSpeedNetworkingPeerUseCase:
              BlockSpeedNetworkingPeerUseCase(repo),
          unblockSpeedNetworkingPeerUseCase:
              UnblockSpeedNetworkingPeerUseCase(repo),
          getEventDetailsUseCase: GetSpeedNetworkingEventDetailsUseCase(repo),
          coordinator: coordinator,
        );

        bloc.add(const JoinSpeedNetworkingSession('ev_1'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        var inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.canExtend, isTrue);

        // 1st Extend
        bloc.add(const ExtendCallRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        inCall = bloc.state as SpeedNetworkingInCall;
        expect(inCall.canExtend, isTrue); // 1 < 2, still allowed

        // Cooldown tick
        for (int i = 0; i < 5; i++) {
          bloc.add(const CallTimerTicked());
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));

        // 2nd Extend (reaches admin limit 2)
        bloc.add(const ExtendCallRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        inCall = bloc.state as SpeedNetworkingInCall;
        // 2 >= 2, canExtend must now be false!
        expect(inCall.canExtend, isFalse);

        await bloc.close();
      },
    );
  });
}
