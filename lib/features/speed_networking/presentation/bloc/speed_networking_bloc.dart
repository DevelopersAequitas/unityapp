import 'dart:async';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../domain/entities/peer_profile_entity.dart';
import '../../domain/entities/speed_networking_event_entity.dart';
import '../../domain/entities/speed_networking_match_entity.dart';
import '../../domain/usecases/block_speed_networking_peer_usecase.dart';
import '../../domain/usecases/get_next_speed_networking_match_usecase.dart';
import '../../domain/usecases/get_speed_networking_blocked_peers_usecase.dart';
import '../../domain/usecases/get_speed_networking_event_details_usecase.dart';
import '../../domain/usecases/get_speed_networking_summary_usecase.dart';
import '../../domain/usecases/join_speed_networking_usecase.dart';
import '../../domain/usecases/leave_speed_networking_usecase.dart';
import '../../domain/usecases/send_speed_networking_heartbeat_usecase.dart';
import '../../domain/usecases/submit_speed_networking_match_action_usecase.dart';
import '../../domain/usecases/unblock_speed_networking_peer_usecase.dart';
import '../../domain/usecases/verify_speed_networking_payment_usecase.dart';
import '../../../../core/services/agora_rtc_service.dart';
import 'speed_networking_call_coordinator.dart';
import 'speed_networking_event.dart';
import 'speed_networking_state.dart';
import 'speed_networking_timer_manager.dart';

class SpeedNetworkingBloc
    extends Bloc<SpeedNetworkingEvent, SpeedNetworkingState> {
  static const int defaultMatchPreviewSeconds = 15;

  final JoinSpeedNetworkingUseCase joinUseCase;
  final SendSpeedNetworkingHeartbeatUseCase heartbeatUseCase;
  final GetNextSpeedNetworkingMatchUseCase nextMatchUseCase;
  final LeaveSpeedNetworkingUseCase leaveUseCase;
  final VerifySpeedNetworkingPaymentUseCase verifyPaymentUseCase;
  final GetSpeedNetworkingSummaryUseCase getSummaryUseCase;
  final SubmitSpeedNetworkingMatchActionUseCase submitMatchActionUseCase;
  final GetSpeedNetworkingBlockedPeersUseCase getBlockedPeersUseCase;
  final BlockSpeedNetworkingPeerUseCase blockSpeedNetworkingPeerUseCase;
  final UnblockSpeedNetworkingPeerUseCase unblockSpeedNetworkingPeerUseCase;
  final GetSpeedNetworkingEventDetailsUseCase? getEventDetailsUseCase;
  final SpeedNetworkingCallCoordinator coordinator;

  final SpeedNetworkingTimerManager _timers = SpeedNetworkingTimerManager();
  final Map<String, PeerProfileEntity> _accumulatedPeers = {};
  final Set<String> _blockedPeerIds = {};
  final Set<String> _sessionSkippedPeerIds = {};
  final Set<String> _lockedExcludedChannelIds = {};
  final Set<String> _connectedChannelIds = {};
  final Map<String, DateTime> _debouncedChannelExpirations = {};

  String _eventId = '';
  bool _agoraInitialized = false;
  String? _activeAgoraChannelId;
  int? _currentRemoteUid;
  SpeedNetworkingEventEntity? _eventDetails;
  DateTime? _lastEventDetailsFetchAt;
  DateTime? _activeCallStartedAt;
  DateTime? _activeCallExpiresAt;
  int _activeCallInitialSeconds = 0;
  int _activeCallTickSeconds = 0;
  int _userRoundCount = 0;
  String? _lastCountedRoundChannelId;
  bool _isActionInFlight = false;
  bool _isNextMatchInFlight = false;

  SpeedNetworkingBloc({
    required this.joinUseCase,
    required this.heartbeatUseCase,
    required this.nextMatchUseCase,
    required this.leaveUseCase,
    required this.verifyPaymentUseCase,
    required this.getSummaryUseCase,
    required this.submitMatchActionUseCase,
    required this.getBlockedPeersUseCase,
    required this.blockSpeedNetworkingPeerUseCase,
    required this.unblockSpeedNetworkingPeerUseCase,
    this.getEventDetailsUseCase,
    required this.coordinator,
  }) : super(const SpeedNetworkingInitial()) {
    on<JoinSpeedNetworkingSession>(_onJoin);
    on<VerifyPaymentAndJoin>(_onVerifyPayment);
    on<HeartbeatTriggered>(_onHeartbeat);
    on<InCallSyncTriggered>(_onInCallSync);
    on<CallTimerTicked>(_onTimerTick);
    on<RoundEnded>(_onRoundEnded);
    on<StartBreak>(_onStartBreak);
    on<BreakTimerTicked>(_onBreakTimerTick);
    on<EndBreakEarly>(_onEndBreakEarly);
    on<AcceptIncomingMatch>(_onAcceptIncomingMatch);
    on<DeclineIncomingMatch>(_onDeclineIncomingMatch);
    on<AcceptMatchedPeer>(_onAcceptMatchedPeer);
    on<DeclineMatchedPeer>(_onDeclineMatchedPeer);
    on<MatchPreviewTimerTicked>(_onMatchPreviewTimerTick);
    on<BlockAndSkipPeer>(_onBlockAndSkipPeer);
    on<UnblockPeerFromMatching>(_onUnblockPeerFromMatching);
    on<SyncBlockedPeers>(_onSyncBlockedPeers);
    on<NextMatchRequested>(_onNextMatch);
    on<NextPeerDuringCallRequested>(_onNextPeerDuringCall);
    on<ExtendCallRequested>(_onExtendCallRequested);
    on<LeaveSpeedNetworkingSession>(_onLeave);
    on<RetrySummaryRequested>(_onRetrySummary);
    on<AppLifecycleResumed>(_onAppLifecycleResumed);
    on<ToggleMicrophone>((_, emit) async {
      if (state is SpeedNetworkingInCall) {
        emit(await coordinator.toggleMicState(state as SpeedNetworkingInCall));
      }
    });
    on<ToggleVideoCamera>((_, emit) async {
      if (state is SpeedNetworkingInCall) {
        emit(
          await coordinator.toggleVideoState(state as SpeedNetworkingInCall),
        );
      }
    });
    on<SwitchCameraDevice>((_, emit) async {
      if (state is SpeedNetworkingInCall) {
        emit(await coordinator.switchCamState(state as SpeedNetworkingInCall));
      }
    });
    on<RemoteUserJoined>(_onRemoteUserJoined);
    on<RemoteUserLeft>(_onRemoteUserLeft);
    on<RemoteVideoMutedChanged>((e, emit) {
      if (state is SpeedNetworkingInCall) {
        emit(
          (state as SpeedNetworkingInCall).copyWith(
            isRemoteVideoMuted: e.isMuted,
          ),
        );
      }
    });
    on<RemoteAudioMutedChanged>((e, emit) {
      if (state is SpeedNetworkingInCall) {
        emit(
          (state as SpeedNetworkingInCall).copyWith(
            isRemoteAudioMuted: e.isMuted,
          ),
        );
      }
    });
  }

  Future<void> _ensureAgoraInitialized(String? appId) async {
    if (_agoraInitialized) return;
    await coordinator.init(
      appId: appId,
      onUserJoined: (uid) => add(RemoteUserJoined(uid)),
      onUserLeft: () => add(const RemoteUserLeft(0)),
      onRemoteVideoMuted: (uid, isMuted) =>
          add(RemoteVideoMutedChanged(uid: uid, isMuted: isMuted)),
      onRemoteAudioMuted: (uid, isMuted) =>
          add(RemoteAudioMutedChanged(uid: uid, isMuted: isMuted)),
    );
    _agoraInitialized = true;
  }

  Future<void> _joinAgoraChannel(SpeedNetworkingMatchEntity m) async {
    if (m.channelId.isEmpty) return;
    if (_activeAgoraChannelId == m.channelId) return;
    await _ensureAgoraInitialized(m.agoraAppId);
    await coordinator.join(m.channelId, m.agoraToken);
    _activeAgoraChannelId = m.channelId;
  }

  Future<void> _leaveAgoraChannel() async {
    _activeAgoraChannelId = null;
    _currentRemoteUid = null;
    _activeCallStartedAt = null;
    _activeCallExpiresAt = null;
    _activeCallInitialSeconds = 0;
    _activeCallTickSeconds = 0;
    await coordinator.leave();
  }

  bool _isMatchExcluded(SpeedNetworkingMatchEntity m) {
    if (m.channelId.isNotEmpty &&
        _lockedExcludedChannelIds.contains(m.channelId)) {
      return true;
    }
    final debouncedUntil = m.channelId.isNotEmpty
        ? _debouncedChannelExpirations[m.channelId]
        : null;
    if (debouncedUntil != null && DateTime.now().isBefore(debouncedUntil)) {
      return true;
    }
    final peerId = m.peer?.id ?? '';
    if (peerId.isNotEmpty) {
      if (_blockedPeerIds.contains(peerId)) {
        return true;
      }
      if (_sessionSkippedPeerIds.contains(peerId) && !m.isRecycledSkip) {
        return true;
      }
      if (_accumulatedPeers.containsKey(peerId) &&
          !_connectedChannelIds.contains(m.channelId)) {
        return true;
      }
    }
    return false;
  }

  void _finalizeActiveCallDuration(
    SpeedNetworkingInCall cur, {
    bool completedFullRound = false,
  }) {
    final peer = cur.match.peer;
    if (peer == null || peer.id.isEmpty || _blockedPeerIds.contains(peer.id)) {
      return;
    }
    final int measured;
    if (completedFullRound || cur.secondsRemaining <= 1) {
      measured = math.max(_activeCallInitialSeconds, _activeCallTickSeconds);
    } else {
      final elapsedByCountdown =
          (_activeCallInitialSeconds - cur.secondsRemaining).clamp(
            0,
            _activeCallInitialSeconds,
          );
      final elapsedByClock = _activeCallStartedAt != null
          ? DateTime.now().difference(_activeCallStartedAt!).inSeconds
          : 0;
      measured = [
        elapsedByCountdown,
        _activeCallTickSeconds,
        elapsedByClock,
        1,
      ].reduce(math.max);
    }
    final existing = _accumulatedPeers[peer.id];
    final totalDuration = math.max(
      existing?.interactionDurationSeconds ?? 0,
      measured,
    );
    _accumulatedPeers[peer.id] = peer.copyWith(
      interactionDurationSeconds: totalDuration,
      p2pLogged: totalDuration >= PeerProfileEntity.minQualifyingCallSeconds,
    );
  }

  Future<void> _onRemoteUserJoined(
    RemoteUserJoined e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    _currentRemoteUid = e.uid;
    // Never transition from MatchPreview to InCall solely on Agora callback.
    // Meeting establishment must be authoritatively confirmed by backend.
    if (state is SpeedNetworkingInCall) {
      emit(
        (state as SpeedNetworkingInCall).copyWith(
          remoteUid: e.uid,
          isRemoteVideoMuted: false,
          isRemoteAudioMuted: false,
        ),
      );
    }
  }

  Future<void> _onRemoteUserLeft(
    RemoteUserLeft e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is SpeedNetworkingInCall) {
      final cur = state as SpeedNetworkingInCall;
      if (cur.isExtending) {
        // Do not clear remote UID or terminate call while extend handshake is in progress.
        return;
      }
      _currentRemoteUid = null;
      _finalizeActiveCallDuration(cur);
      emit(
        cur.copyWith(
          clearRemoteUid: true,
          isRemoteVideoMuted: false,
          isRemoteAudioMuted: false,
        ),
      );
      add(const RoundEnded(expiredNaturally: false));
    } else {
      _currentRemoteUid = null;
    }
  }

  List<PeerProfileEntity> _buildInteractedPeers(SpeedNetworkingMatchEntity? m) {
    final map = <String, PeerProfileEntity>{};
    for (final p in _accumulatedPeers.values) {
      if (p.id.isNotEmpty && !_blockedPeerIds.contains(p.id)) {
        map[p.id] = p;
      }
    }
    if (m != null) {
      for (final p in m.interactedPeers) {
        if (p.id.isNotEmpty && !_blockedPeerIds.contains(p.id)) {
          map[p.id] = p;
        }
      }
    }
    return map.values.toList();
  }

  Future<void> _emitCompletedWithSummary(
    Emitter<SpeedNetworkingState> emit, {
    required String fallbackMessage,
    required int initialRounds,
    required List<PeerProfileEntity> localPeers,
    bool showLoadingFirst = false,
  }) async {
    final filteredLocal = localPeers
        .where((p) => !_blockedPeerIds.contains(p.id))
        .toList();
    emit(
      SpeedNetworkingCompleted(
        eventId: _eventId,
        message: fallbackMessage,
        roundsCompleted: initialRounds > 0
            ? initialRounds
            : filteredLocal.length,
        interactedPeers: filteredLocal,
        isLoadingSummary: showLoadingFirst,
      ),
    );
    try {
      final summary = await getSummaryUseCase(_eventId);
      final mergedPeersMap = <String, PeerProfileEntity>{};
      for (final p in filteredLocal) {
        if (p.id.isNotEmpty && !_blockedPeerIds.contains(p.id)) {
          mergedPeersMap[p.id] = p;
        }
      }
      for (final p in summary.interactedPeers) {
        if (p.id.isNotEmpty && !_blockedPeerIds.contains(p.id)) {
          final existing = mergedPeersMap[p.id];
          if (existing != null &&
              existing.interactionDurationSeconds > 0 &&
              p.interactionDurationSeconds <= 0) {
            mergedPeersMap[p.id] = p.copyWith(
              interactionDurationSeconds: existing.interactionDurationSeconds,
              p2pLogged: existing.p2pLogged,
            );
          } else {
            mergedPeersMap[p.id] = p;
          }
        }
      }
      final mergedPeers = mergedPeersMap.values.toList();
      final rounds = summary.roundsCompleted > 0
          ? summary.roundsCompleted
          : (initialRounds > 0 ? initialRounds : mergedPeers.length);

      emit(
        SpeedNetworkingCompleted(
          eventId: _eventId,
          message: summary.message.isNotEmpty
              ? summary.message
              : fallbackMessage,
          roundsCompleted: rounds,
          interactedPeers: mergedPeers,
          qualifyingPeersCount: summary.qualifyingPeersCount,
          lifeImpactEarned: summary.lifeImpactEarned,
          coinsEarned: summary.coinsEarned,
          peersMetCount: summary.peersMetCount,
          isLoadingSummary: false,
        ),
      );
    } catch (err) {
      if (showLoadingFirst) {
        emit(
          SpeedNetworkingCompleted(
            eventId: _eventId,
            message: fallbackMessage,
            roundsCompleted: initialRounds > 0
                ? initialRounds
                : filteredLocal.length,
            interactedPeers: filteredLocal,
            isLoadingSummary: false,
            summaryError: filteredLocal.isEmpty
                ? 'Unable to load meeting summary from server. Please retry.'
                : null,
          ),
        );
      }
    }
  }

  bool _isTerminalEventStatus(SpeedNetworkingEventEntity details) {
    final s = details.status.toLowerCase().trim();
    return s == 'completed' ||
        s == 'ended' ||
        s == 'closed' ||
        s == 'cancelled' ||
        s == 'finished' ||
        s == 'expired' ||
        details.actionButtonType?.toUpperCase() == 'EVENT_CLOSED';
  }

  Future<bool> _isEventEndedNow({SpeedNetworkingMatchEntity? match}) async {
    if (match != null) {
      final st = match.status.toLowerCase().trim();
      final mst = match.matchStatus.toLowerCase().trim();
      final msg = (match.message ?? '').toLowerCase();
      if (st == 'event_ended' ||
          st == 'ended' ||
          st == 'closed' ||
          st == 'expired' ||
          mst == 'event_ended' ||
          mst == 'ended' ||
          msg.contains('event has ended') ||
          msg.contains('time has ended')) {
        return true;
      }
    }

    if (getEventDetailsUseCase != null &&
        _eventId.isNotEmpty &&
        (_eventDetails == null ||
            _lastEventDetailsFetchAt == null ||
            DateTime.now().difference(_lastEventDetailsFetchAt!) >
                const Duration(seconds: 10))) {
      try {
        final refreshed = await getEventDetailsUseCase!(_eventId);
        if (refreshed != null) {
          _eventDetails = refreshed;
        }
        _lastEventDetailsFetchAt = DateTime.now();
      } catch (_) {}
    }

    if (_eventDetails != null) {
      if (_eventDetails!.endDateTime != null) {
        if (_isTerminalEventStatus(_eventDetails!)) return true;
        return !DateTime.now().isBefore(_eventDetails!.endDateTime!);
      }
      return _eventDetails!.isEndedByTimeOrStatus;
    }

    if (match != null && match.hasMetAllPeers) {
      return false;
    }
    return false;
  }

  void _enterWaitingRoomForNextPeer(
    Emitter<SpeedNetworkingState> emit, {
    String title = 'Speed Networking',
    int peersInMeetingsCount = 0,
    int activeAttendeesCount = 0,
    int? availablePeersCount,
    bool isPaused = false,
    String? message,
  }) {
    emit(
      SpeedNetworkingWaitingRoom(
        eventId: _eventId,
        title: title.isNotEmpty ? title : 'Speed Networking',
        activeAttendeesCount: activeAttendeesCount,
        peersInMeetingsCount: peersInMeetingsCount,
        availablePeersCount: availablePeersCount,
        isPaused: isPaused,
        message: (message != null && message.isNotEmpty)
            ? message
            : "We're looking for an available peer so you can continue building meaningful connections.",
      ),
    );
    _timers.startHeartbeat(
      () => add(const HeartbeatTriggered()),
      fireImmediately: true,
    );
  }

  Future<void> _onJoin(
    JoinSpeedNetworkingSession e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    _eventId = e.eventId;
    _accumulatedPeers.clear();
    _sessionSkippedPeerIds.clear();
    _lockedExcludedChannelIds.clear();
    _connectedChannelIds.clear();
    _debouncedChannelExpirations.clear();
    _currentRemoteUid = null;
    _activeAgoraChannelId = null;
    _eventDetails = null;
    _lastEventDetailsFetchAt = null;
    _activeCallStartedAt = null;
    _activeCallExpiresAt = null;
    _activeCallInitialSeconds = 0;
    _activeCallTickSeconds = 0;
    _userRoundCount = 0;
    _lastCountedRoundChannelId = null;
    _isActionInFlight = false;
    _isNextMatchInFlight = false;

    emit(
      const SpeedNetworkingLoading(message: 'Joining Speed Networking...'),
    );
    try {
      // 1. Fetch metadata in background concurrently with timeouts so they never block joining
      unawaited(
        Future(() async {
          try {
            final blocked = await getBlockedPeersUseCase().timeout(
              const Duration(seconds: 4),
            );
            _blockedPeerIds
              ..clear()
              ..addAll(blocked.map((p) => p.id).where((id) => id.isNotEmpty));
          } catch (_) {}
        }),
      );

      if (getEventDetailsUseCase != null && e.eventId.isNotEmpty) {
        unawaited(
          Future(() async {
            try {
              _eventDetails = await getEventDetailsUseCase!(e.eventId).timeout(
                const Duration(seconds: 4),
              );
              _lastEventDetailsFetchAt = DateTime.now();
            } catch (_) {}
          }),
        );
      }

      // 2. Request mic/camera permissions with safety timeout so dialog never hangs the join flow
      try {
        await AgoraRtcService.requestPermissions().timeout(
          const Duration(seconds: 3),
        );
      } catch (_) {}

      // 3. Join the session with safety timeout
      final match = await joinUseCase(e.eventId).timeout(
        const Duration(seconds: 10),
      );

      // 4. Pre-warm Agora RTC initialization asynchronously in background
      if (match.agoraAppId != null && match.agoraAppId!.isNotEmpty) {
        unawaited(_ensureAgoraInitialized(match.agoraAppId));
      }

      // 5. Handle match immediately without waiting for native engine initialization
      await _handleMatch(match, emit);
    } catch (err) {
      emit(SpeedNetworkingError(message: err.toString(), eventId: _eventId));
    }
  }

  Future<void> _onVerifyPayment(
    VerifyPaymentAndJoin e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    emit(const SpeedNetworkingLoading(message: 'Verifying payment...'));
    try {
      final ok = await verifyPaymentUseCase(
        eventId: e.eventId,
        razorpayOrderId: e.orderId,
        razorpayPaymentId: e.paymentId,
        razorpaySignature: e.signature,
      );
      if (ok) {
        add(JoinSpeedNetworkingSession(e.eventId));
      } else {
        emit(
          SpeedNetworkingError(
            message: 'Payment verification failed',
            eventId: e.eventId,
          ),
        );
      }
    } catch (err) {
      emit(SpeedNetworkingError(message: err.toString(), eventId: e.eventId));
    }
  }

  Future<void> _handleMatch(
    SpeedNetworkingMatchEntity m,
    Emitter<SpeedNetworkingState> emit, {
    bool fromManualFindNext = false,
  }) async {
    _timers.stopAll();
    if (m.requiresPayment && m.razorpayPayload != null) {
      emit(
        SpeedNetworkingPaymentRequired(
          eventId: _eventId,
          razorpayPayload: m.razorpayPayload!,
          message: m.message ?? 'Payment required to join.',
        ),
      );
      return;
    }
    if (m.circleRestricted || !m.canJoin) {
      emit(
        SpeedNetworkingAccessRestricted(
          eventId: _eventId,
          message: m.message ?? 'Access restricted',
          isCircleRestricted: m.circleRestricted,
        ),
      );
      return;
    }
    if (m.completed || m.hasMetAllPeers) {
      await _leaveAgoraChannel();
      final eventEnded = await _isEventEndedNow(match: m);
      if (!eventEnded) {
        _enterWaitingRoomForNextPeer(emit, title: m.title);
        return;
      }
      final localPeers = _buildInteractedPeers(m);
      final initialRounds = m.currentRound > 0
          ? m.currentRound
          : localPeers.length;
      await _emitCompletedWithSummary(
        emit,
        fallbackMessage: m.message ?? 'Speed Networking has concluded.',
        initialRounds: initialRounds,
        localPeers: localPeers,
      );
      return;
    }
    if (!m.isWaiting && !m.isBreakRound && m.channelId.isNotEmpty) {
      if (m.peer != null && m.peer!.id.isNotEmpty) {
        final peerId = m.peer!.id;

        // If explicitly blocked, block and leave immediately
        if (_blockedPeerIds.contains(peerId)) {
          unawaited(
            submitMatchActionUseCase(
              eventId: _eventId,
              action: 'block',
              peerId: peerId,
              channelId: m.channelId,
              matchId: m.matchId,
            ),
          );
          await _leaveAgoraChannel();
          if (fromManualFindNext) {
            emit(
              SpeedNetworkingNextPeerRequired(
                eventId: _eventId,
                reason: NextPeerRequiredReason.noPeersAvailable,
                noPeersAvailable: true,
              ),
            );
          } else {
            _enterWaitingRoomForNextPeer(emit, title: m.title);
          }
          return;
        }

        // If call is already confirmed active / both accepted, connect immediately
        if (m.bothAccepted ||
            m.matchStatus == 'in_call' ||
            m.matchStatus == 'connected' ||
            _connectedChannelIds.contains(m.channelId)) {
          _sessionSkippedPeerIds.remove(peerId);
          _accumulatedPeers[peerId] = m.peer!;
          _connectedChannelIds.add(m.channelId);
          await _connectToCall(m, emit, remoteUid: _currentRemoteUid);
          return;
        }

        if (_isMatchExcluded(m)) {
          await _leaveAgoraChannel();
          if (fromManualFindNext) {
            emit(
              SpeedNetworkingNextPeerRequired(
                eventId: _eventId,
                reason: NextPeerRequiredReason.noPeersAvailable,
                noPeersAvailable: true,
              ),
            );
          } else {
            _enterWaitingRoomForNextPeer(emit, title: m.title);
          }
          return;
        }

        if (m.isRecycledSkip) {
          _sessionSkippedPeerIds.remove(peerId);
        }

        await _leaveAgoraChannel();

        int previewDuration = m.previewDurationSeconds > 0
            ? m.previewDurationSeconds
            : defaultMatchPreviewSeconds;
        if (m.previewExpiresAt != null) {
          final refNow = m.serverTime ?? DateTime.now().toUtc();
          final diff = m.previewExpiresAt!.difference(refNow).inSeconds;
          previewDuration = diff > 0 ? diff : 1;
        }

        emit(
          SpeedNetworkingMatchPreview(
            eventId: _eventId,
            match: m,
            peer: m.peer!,
            secondsRemaining: previewDuration,
            isAcceptedByMe: m.myDecision == 'accepted',
            peerAccepted: m.peerDecision == 'accepted',
          ),
        );
        _timers.startPreviewCountdown(
          () => add(const MatchPreviewTimerTicked()),
        );
        _timers.startHeartbeat(
          () => add(const HeartbeatTriggered()),
          intervalSeconds: 1,
        );
        return;
      }

      if (m.bothAccepted ||
          m.matchStatus == 'in_call' ||
          m.matchStatus == 'connected') {
        await _connectToCall(m, emit, remoteUid: _currentRemoteUid);
        return;
      }
    }

    await _leaveAgoraChannel();
    if (fromManualFindNext && m.isWaiting) {
      _enterWaitingRoomForNextPeer(
        emit,
        title: m.title,
        isPaused: m.isPaused,
        message: m.message,
      );
      return;
    }
    _enterWaitingRoomForNextPeer(
      emit,
      title: m.title,
      isPaused: m.isPaused,
      message: m.isBreakRound ? 'Break between rounds...' : m.message,
    );
  }

  int _resolveMeetingDurationSeconds(SpeedNetworkingMatchEntity m) {
    if (m.roundDurationSeconds > 0) return m.roundDurationSeconds;
    if (_eventDetails != null && _eventDetails!.roundDurationSeconds > 0) {
      return _eventDetails!.roundDurationSeconds;
    }
    return 0;
  }

  int _resolveInitialCallSeconds(SpeedNetworkingMatchEntity m) {
    final configuredDuration = _resolveMeetingDurationSeconds(m);
    if (m.callExpiresAt != null) {
      final refNow = m.serverTime ?? DateTime.now().toUtc();
      final serverRemaining = m.callExpiresAt!.difference(refNow).inSeconds;
      return math.max(0, serverRemaining);
    }
    if (m.remainingSeconds > 0) {
      return m.remainingSeconds;
    }
    return configuredDuration;
  }

  Future<void> _connectToCall(
    SpeedNetworkingMatchEntity m,
    Emitter<SpeedNetworkingState> emit, {
    int? remoteUid,
  }) async {
    _timers.stopAll();
    final configuredDuration = _resolveMeetingDurationSeconds(m);
    final s = _resolveInitialCallSeconds(m);

    if (s <= 0 && (configuredDuration > 0 || m.callExpiresAt != null)) {
      // Server-authoritative timestamp says meeting already expired.
      await _leaveAgoraChannel();
      if (m.channelId.isNotEmpty) {
        _connectedChannelIds.remove(m.channelId);
      }
      final allPeers = _buildInteractedPeers(m);
      emit(
        SpeedNetworkingRoundFinished(
          eventId: _eventId,
          lastMetPeer: m.peer,
          currentRound: m.currentRound > 0 ? m.currentRound : allPeers.length,
          totalRounds: m.totalRounds,
          interactedPeers: allPeers,
        ),
      );
      return;
    }

    final initialSeconds = s > 0 ? s : configuredDuration;
    _activeCallStartedAt = DateTime.now();
    _activeCallExpiresAt = initialSeconds > 0
        ? DateTime.now().add(Duration(seconds: initialSeconds))
        : null;
    _activeCallInitialSeconds = initialSeconds;
    _activeCallTickSeconds = 0;

    if (m.peer != null &&
        m.peer!.id.isNotEmpty &&
        !_blockedPeerIds.contains(m.peer!.id)) {
      _sessionSkippedPeerIds.remove(m.peer!.id);
      final prevDuration = math.max(
        _accumulatedPeers[m.peer!.id]?.interactionDurationSeconds ?? 0,
        m.peer!.interactionDurationSeconds,
      );
      _accumulatedPeers[m.peer!.id] = m.peer!.copyWith(
        interactionDurationSeconds: math.max(1, prevDuration),
        p2pLogged: prevDuration >= PeerProfileEntity.minQualifyingCallSeconds,
      );
    }
    if (m.channelId.isNotEmpty) {
      _connectedChannelIds.add(m.channelId);
    }
    final roundKey = m.channelId.isNotEmpty
        ? m.channelId
        : '${m.matchId ?? ''}_${m.peer?.id ?? ''}';
    if (_userRoundCount == 0) {
      final currentPeerId = m.peer?.id ?? '';
      final priorPeersCount = m.interactedPeers
          .where((p) => p.id.isNotEmpty && p.id != currentPeerId)
          .length;
      _userRoundCount = priorPeersCount + 1;
      if (roundKey.isNotEmpty) {
        _lastCountedRoundChannelId = roundKey;
      }
    } else if (roundKey.isEmpty || _lastCountedRoundChannelId != roundKey) {
      if (roundKey.isNotEmpty) {
        _lastCountedRoundChannelId = roundKey;
      }
      _userRoundCount += 1;
    }
    emit(
      SpeedNetworkingInCall(
        eventId: _eventId,
        match: m,
        secondsRemaining: initialSeconds,
        remoteUid: remoteUid ?? _currentRemoteUid,
        callExpiresAt: m.callExpiresAt ?? _activeCallExpiresAt,
        canExtend: m.canExtend && (m.extendCount < m.maxExtendLimit),
        currentRound: _userRoundCount,
      ),
    );
    _timers.startCallCountdown(() => add(const CallTimerTicked()));
    _timers.startCallSync(() => add(const InCallSyncTriggered()));
    try {
      await _joinAgoraChannel(m);
    } catch (_) {}
  }

  bool _isMatchEndedOrSkippedByPeer(SpeedNetworkingMatchEntity m) =>
      m.isWaiting ||
      m.matchStatus == 'skipped' ||
      m.matchStatus == 'blocked' ||
      m.matchStatus == 'declined' ||
      m.matchStatus == 'cancelled' ||
      m.matchStatus == 'expired' ||
      m.peerDecision == 'skip' ||
      m.peerDecision == 'block';

  Future<void> _handleSkippedPreviewMatch(
    SpeedNetworkingMatchPreview cur,
    Emitter<SpeedNetworkingState> emit, {
    required NextPeerRequiredReason reason,
  }) async {
    _timers.stopPreviewCountdown();
    _timers.stopAll();
    if (cur.match.channelId.isNotEmpty) {
      _lockedExcludedChannelIds.add(cur.match.channelId);
      _debouncedChannelExpirations[cur.match.channelId] = DateTime.now().add(
        const Duration(seconds: 30),
      );
    }
    if (cur.peer.id.isNotEmpty) {
      _accumulatedPeers.remove(cur.peer.id);
      if (reason == NextPeerRequiredReason.blocked) {
        _blockedPeerIds.add(cur.peer.id);
      } else if (reason == NextPeerRequiredReason.skipped ||
          reason == NextPeerRequiredReason.peerSkipped) {
        _sessionSkippedPeerIds.add(cur.peer.id);
      }
    }
    await _leaveAgoraChannel();
    emit(
      SpeedNetworkingNextPeerRequired(
        eventId: _eventId,
        reason: reason,
        previousPeerName: cur.peer.name,
      ),
    );
  }

  Future<void> _onAcceptMatchedPeer(
    AcceptMatchedPeer e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingMatchPreview) return;
    final cur = state as SpeedNetworkingMatchPreview;
    if (cur.isAcceptedByMe || cur.isConnecting || _isActionInFlight) return;
    if (_isMatchExcluded(cur.match)) return;

    _isActionInFlight = true;
    emit(cur.copyWith(isAcceptedByMe: true, isConnecting: true));

    SpeedNetworkingMatchEntity? updatedMatch;
    try {
      updatedMatch = await submitMatchActionUseCase(
        eventId: _eventId,
        action: 'connect',
        peerId: cur.peer.id,
        channelId: cur.match.channelId,
        matchId: cur.match.matchId,
      );
    } catch (_) {
      updatedMatch = null;
    } finally {
      _isActionInFlight = false;
    }

    if (state is! SpeedNetworkingMatchPreview) return;
    final latest = state as SpeedNetworkingMatchPreview;
    if (latest.match.channelId != cur.match.channelId ||
        _lockedExcludedChannelIds.contains(cur.match.channelId)) {
      return;
    }

    if (updatedMatch != null) {
      if (updatedMatch.completed || updatedMatch.hasMetAllPeers) {
        _timers.stopPreviewCountdown();
        await _leaveAgoraChannel();
        await _handleMatch(updatedMatch, emit);
        return;
      }
      if (_isMatchEndedOrSkippedByPeer(updatedMatch)) {
        final peerBlocked =
            updatedMatch.matchStatus == 'blocked' ||
            updatedMatch.peerDecision == 'block';
        final isExpired = updatedMatch.matchStatus == 'expired';
        await _handleSkippedPreviewMatch(
          cur,
          emit,
          reason: peerBlocked
              ? NextPeerRequiredReason.blocked
              : (isExpired
                    ? NextPeerRequiredReason.suggestionExpired
                    : NextPeerRequiredReason.peerSkipped),
        );
        return;
      }
      if (updatedMatch.bothAccepted ||
          updatedMatch.matchStatus == 'in_call' ||
          updatedMatch.matchStatus == 'connected') {
        _timers.stopPreviewCountdown();
        await _connectToCall(updatedMatch, emit, remoteUid: _currentRemoteUid);
        return;
      }
      emit(
        latest.copyWith(
          isConnecting: false,
          peerAccepted: updatedMatch.peerDecision == 'accepted',
          match: updatedMatch,
        ),
      );
      _timers.startHeartbeat(
        () => add(const HeartbeatTriggered()),
        intervalSeconds: 1,
        fireImmediately: true,
      );
    } else {
      emit(latest.copyWith(isConnecting: false));
    }
  }

  Future<void> _onDeclineMatchedPeer(
    DeclineMatchedPeer e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingMatchPreview) return;
    final cur = state as SpeedNetworkingMatchPreview;
    if (_isActionInFlight) return;
    _isActionInFlight = true;

    _timers.stopPreviewCountdown();
    _timers.stopAll();
    if (cur.match.channelId.isNotEmpty) {
      _lockedExcludedChannelIds.add(cur.match.channelId);
      _debouncedChannelExpirations[cur.match.channelId] = DateTime.now().add(
        const Duration(seconds: 30),
      );
    }
    if (cur.peer.id.isNotEmpty) {
      _sessionSkippedPeerIds.add(cur.peer.id);
      _accumulatedPeers.remove(cur.peer.id);
    }

    emit(
      SpeedNetworkingSkipProcessing(
        eventId: _eventId,
        peer: cur.peer,
        message: 'Skipping ${cur.peer.name}...',
      ),
    );

    try {
      if (cur.isAcceptedByMe || _activeAgoraChannelId != null) {
        await _leaveAgoraChannel();
      }

      final actionResult = await submitMatchActionUseCase(
        eventId: _eventId,
        action: 'skip',
        peerId: cur.peer.id,
        channelId: cur.match.channelId,
        matchId: cur.match.matchId,
      );

      // Conflict check: only if backend reports the meeting was already atomically
      // established with BOTH accepted BEFORE this skip arrived.
      if (actionResult != null &&
          (actionResult.bothAccepted ||
              actionResult.matchStatus == 'in_call' ||
              actionResult.matchStatus == 'connected') &&
          actionResult.myDecision == 'accepted' &&
          actionResult.peerDecision == 'accepted') {
        _lockedExcludedChannelIds.remove(cur.match.channelId);
        _sessionSkippedPeerIds.remove(cur.peer.id);
        await _connectToCall(actionResult, emit, remoteUid: _currentRemoteUid);
        return;
      }
    } catch (_) {
      // Proceed cleanly to Find Next Peer screen even on offline/timeout.
    } finally {
      _isActionInFlight = false;
    }

    emit(
      SpeedNetworkingNextPeerRequired(
        eventId: _eventId,
        reason: NextPeerRequiredReason.skipped,
        previousPeerName: cur.peer.name,
      ),
    );
  }

  Future<void> _onMatchPreviewTimerTick(
    MatchPreviewTimerTicked e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingMatchPreview) return;
    final cur = state as SpeedNetworkingMatchPreview;
    if (cur.secondsRemaining > 1) {
      emit(cur.copyWith(secondsRemaining: cur.secondsRemaining - 1));
      return;
    }

    // Countdown expired without user pressing Skip or Block -> reconcile
    // auto-connect with backend instead of discarding the match.
    _timers.stopPreviewCountdown();
    emit(
      cur.copyWith(
        secondsRemaining: 0,
        isAcceptedByMe: true,
        isConnecting: true,
      ),
    );

    SpeedNetworkingMatchEntity? updatedMatch;
    try {
      updatedMatch = await submitMatchActionUseCase(
        eventId: _eventId,
        action: 'connect',
        peerId: cur.peer.id,
        channelId: cur.match.channelId,
        matchId: cur.match.matchId,
      );
    } catch (_) {
      updatedMatch = null;
    }

    if (state is! SpeedNetworkingMatchPreview) return;
    final latest = state as SpeedNetworkingMatchPreview;
    if (latest.match.channelId != cur.match.channelId ||
        _lockedExcludedChannelIds.contains(cur.match.channelId)) {
      return;
    }

    if (updatedMatch != null) {
      if (updatedMatch.completed || updatedMatch.hasMetAllPeers) {
        await _leaveAgoraChannel();
        await _handleMatch(updatedMatch, emit);
        return;
      }
      if (_isMatchEndedOrSkippedByPeer(updatedMatch)) {
        final peerBlocked =
            updatedMatch.matchStatus == 'blocked' ||
            updatedMatch.peerDecision == 'block';
        final isExpired = updatedMatch.matchStatus == 'expired';
        await _handleSkippedPreviewMatch(
          cur,
          emit,
          reason: peerBlocked
              ? NextPeerRequiredReason.blocked
              : (isExpired
                    ? NextPeerRequiredReason.suggestionExpired
                    : NextPeerRequiredReason.peerSkipped),
        );
        return;
      }
      if (updatedMatch.bothAccepted ||
          updatedMatch.matchStatus == 'in_call' ||
          updatedMatch.matchStatus == 'connected') {
        await _connectToCall(updatedMatch, emit, remoteUid: _currentRemoteUid);
        return;
      }
      emit(
        latest.copyWith(
          secondsRemaining: 0,
          isAcceptedByMe: true,
          isConnecting: false,
          peerAccepted: updatedMatch.peerDecision == 'accepted',
          match: updatedMatch,
        ),
      );
    } else {
      emit(
        latest.copyWith(
          secondsRemaining: 0,
          isAcceptedByMe: true,
          isConnecting: false,
        ),
      );
    }
    add(const HeartbeatTriggered());
  }

  Future<void> _onBlockAndSkipPeer(
    BlockAndSkipPeer e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (_isActionInFlight) return;
    _isActionInFlight = true;

    String? channelId;
    String? matchId;
    if (state is SpeedNetworkingMatchPreview) {
      final cur = state as SpeedNetworkingMatchPreview;
      channelId = cur.match.channelId;
      matchId = cur.match.matchId;
    } else if (state is SpeedNetworkingInCall) {
      final cur = state as SpeedNetworkingInCall;
      channelId = cur.match.channelId;
      matchId = cur.match.matchId;
    }

    _timers.stopPreviewCountdown();
    _timers.stopAll();

    if (e.peer.id.isNotEmpty) {
      _blockedPeerIds.add(e.peer.id);
      _sessionSkippedPeerIds.remove(e.peer.id);
      _accumulatedPeers.remove(e.peer.id);
    }
    if (channelId != null && channelId.isNotEmpty) {
      _lockedExcludedChannelIds.add(channelId);
      _debouncedChannelExpirations[channelId] = DateTime.now().add(
        const Duration(seconds: 30),
      );
    }

    emit(
      SpeedNetworkingBlockProcessing(
        eventId: _eventId,
        peer: e.peer,
        message: 'Blocking ${e.peer.name}...',
      ),
    );

    try {
      await _leaveAgoraChannel();
      if (e.peer.id.isNotEmpty) {
        try {
          await blockSpeedNetworkingPeerUseCase(
            peerId: e.peer.id,
            eventId: _eventId,
            reason: e.reason,
            peerProfile: e.peer,
          );
        } catch (_) {}
        try {
          await submitMatchActionUseCase(
            eventId: _eventId,
            action: 'block',
            peerId: e.peer.id,
            channelId: channelId,
            matchId: matchId,
            reason: e.reason,
          );
        } catch (_) {}
      }
    } finally {
      _isActionInFlight = false;
    }

    // Block navigates directly into Finding/Waiting for the next peer.
    await _fetchNextMatch(emit, fromManualFindNext: false);
  }

  Future<void> _onUnblockPeerFromMatching(
    UnblockPeerFromMatching e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    _blockedPeerIds.remove(e.peerId);
    try {
      await unblockSpeedNetworkingPeerUseCase(e.peerId);
    } catch (_) {}
  }

  Future<void> _onSyncBlockedPeers(
    SyncBlockedPeers e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    try {
      final blocked = await getBlockedPeersUseCase();
      _blockedPeerIds
        ..clear()
        ..addAll(blocked.map((p) => p.id).where((id) => id.isNotEmpty));
    } catch (_) {}

    _accumulatedPeers.removeWhere((id, _) => _blockedPeerIds.contains(id));

    if (state is SpeedNetworkingMatchPreview) {
      final cur = state as SpeedNetworkingMatchPreview;
      if (_blockedPeerIds.contains(cur.peer.id)) {
        _timers.stopAll();
        await _leaveAgoraChannel();
        if (cur.match.channelId.isNotEmpty) {
          _lockedExcludedChannelIds.add(cur.match.channelId);
        }
        emit(
          SpeedNetworkingNextPeerRequired(
            eventId: _eventId,
            reason: NextPeerRequiredReason.blocked,
            previousPeerName: cur.peer.name,
          ),
        );
      }
    }
  }

  Future<void> _onHeartbeat(
    HeartbeatTriggered e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is SpeedNetworkingWaitingRoom) {
      try {
        final hb = await heartbeatUseCase(_eventId, userStatus: 'waiting');
        if (state is! SpeedNetworkingWaitingRoom) return;
        final cur = state as SpeedNetworkingWaitingRoom;
        final m = hb.match;

        if (await _isEventEndedNow(match: m)) {
          _timers.stopAll();
          final localPeers = _buildInteractedPeers(m);
          await _emitCompletedWithSummary(
            emit,
            fallbackMessage:
                'All Speed Networking rounds have concluded. Great conversations and connections made!',
            initialRounds: localPeers.length,
            localPeers: localPeers,
          );
          return;
        }

        final isEligibleNewMatch =
            hb.hasActiveMatch &&
            m != null &&
            !m.isWaiting &&
            !m.isBreakRound &&
            !m.completed &&
            !m.hasMetAllPeers &&
            m.channelId.isNotEmpty &&
            !_isMatchExcluded(m);

        if (isEligibleNewMatch) {
          await _handleMatch(m, emit);
        } else {
          emit(
            SpeedNetworkingWaitingRoom(
              eventId: cur.eventId,
              title: cur.title,
              activeAttendeesCount: hb.activeAttendeesCount,
              peersInMeetingsCount: hb.effectivePeersInMeetingsCount,
              availablePeersCount: hb.availablePeersCount,
              isPaused: hb.isPaused || (m?.isPaused ?? false),
              message:
                  "We're looking for an available peer so you can continue building meaningful connections.",
            ),
          );
        }
      } catch (_) {}
    } else if (state is SpeedNetworkingOnBreak) {
      try {
        final cur = state as SpeedNetworkingOnBreak;
        final hb = await heartbeatUseCase(
          _eventId,
          userStatus: 'on_break',
          breakRemainingSeconds: cur.secondsRemaining,
        );
        if (state is! SpeedNetworkingOnBreak) return;
        final m = hb.match;
        if (await _isEventEndedNow(match: m)) {
          _timers.stopAll();
          final localPeers = _buildInteractedPeers(m);
          await _emitCompletedWithSummary(
            emit,
            fallbackMessage:
                'All Speed Networking rounds have concluded. Great conversations and connections made!',
            initialRounds: localPeers.length,
            localPeers: localPeers,
          );
          return;
        }
        final isEligibleIncoming =
            hb.hasActiveMatch &&
            m != null &&
            !m.isWaiting &&
            !m.isBreakRound &&
            !m.completed &&
            !m.hasMetAllPeers &&
            !_isMatchExcluded(m);
        if (isEligibleIncoming) {
          emit(
            cur.copyWith(
              incomingMatch: m,
              incomingPeer: m.peer ?? hb.incomingMatchPeer,
            ),
          );
        } else if (hb.incomingMatchPeer != null &&
            !_accumulatedPeers.containsKey(hb.incomingMatchPeer!.id) &&
            !_blockedPeerIds.contains(hb.incomingMatchPeer!.id) &&
            !_sessionSkippedPeerIds.contains(hb.incomingMatchPeer!.id)) {
          emit(cur.copyWith(incomingPeer: hb.incomingMatchPeer));
        }
      } catch (_) {}
    } else if (state is SpeedNetworkingMatchPreview) {
      final cur = state as SpeedNetworkingMatchPreview;
      if (_lockedExcludedChannelIds.contains(cur.match.channelId)) return;
      try {
        final hb = await heartbeatUseCase(
          _eventId,
          userStatus: cur.isAcceptedByMe ? 'accepted' : 'preview',
        );
        if (state is! SpeedNetworkingMatchPreview) return;
        final latest = state as SpeedNetworkingMatchPreview;
        if (latest.match.channelId != cur.match.channelId ||
            _lockedExcludedChannelIds.contains(cur.match.channelId)) {
          return;
        }

        if (hb.match != null &&
            (hb.match!.completed || hb.match!.hasMetAllPeers)) {
          if (await _isEventEndedNow(match: hb.match)) {
            _timers.stopPreviewCountdown();
            await _leaveAgoraChannel();
            await _handleMatch(hb.match!, emit);
            return;
          }
        }

        final m = hb.match;
        if (m != null &&
            !m.isWaiting &&
            !m.isBreakRound &&
            m.channelId == cur.match.channelId &&
            !_isMatchEndedOrSkippedByPeer(m)) {
          if (m.matchStatus == 'in_call' ||
              m.matchStatus == 'connected' ||
              m.bothAccepted) {
            _timers.stopPreviewCountdown();
            await _connectToCall(m, emit, remoteUid: _currentRemoteUid);
            return;
          }
          if (m.peerDecision == 'accepted' && !latest.peerAccepted) {
            emit(latest.copyWith(peerAccepted: true, match: m));
          }
          return;
        }

        final matchIsGone =
            !hb.hasActiveMatch ||
            m == null ||
            m.isWaiting ||
            m.isBreakRound ||
            m.channelId.isEmpty ||
            m.channelId != cur.match.channelId ||
            _isMatchEndedOrSkippedByPeer(m);

        if (matchIsGone) {
          final peerBlocked =
              m?.matchStatus == 'blocked' || m?.peerDecision == 'block';
          final isExpired = m?.matchStatus == 'expired';
          if (m != null &&
              !m.isWaiting &&
              !m.isBreakRound &&
              m.channelId.isNotEmpty &&
              m.channelId != cur.match.channelId &&
              !_isMatchExcluded(m)) {
            _timers.stopPreviewCountdown();
            await _leaveAgoraChannel();
            await _handleMatch(m, emit);
          } else {
            await _handleSkippedPreviewMatch(
              cur,
              emit,
              reason: peerBlocked
                  ? NextPeerRequiredReason.blocked
                  : (isExpired
                        ? NextPeerRequiredReason.suggestionExpired
                        : NextPeerRequiredReason.peerSkipped),
            );
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _onRoundEnded(
    RoundEnded e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingInCall) return;
    final cur = state as SpeedNetworkingInCall;
    _finalizeActiveCallDuration(
      cur,
      completedFullRound: e.expiredNaturally || cur.secondsRemaining <= 1,
    );
    _timers.stopAll();
    _activeCallExpiresAt = null;
    _lastCountedRoundChannelId = null;
    if (cur.match.channelId.isNotEmpty) {
      _connectedChannelIds.remove(cur.match.channelId);
    }
    await _leaveAgoraChannel();

    final allPeers = _buildInteractedPeers(cur.match);
    final completedRoundNumber = _userRoundCount > 0
        ? _userRoundCount
        : (cur.match.currentRound > 0
              ? cur.match.currentRound
              : allPeers.length);

    emit(
      SpeedNetworkingRoundFinished(
        eventId: _eventId,
        lastMetPeer: cur.match.peer,
        currentRound: completedRoundNumber,
        totalRounds: cur.match.totalRounds,
        interactedPeers: allPeers,
      ),
    );
  }

  Future<void> _onNextPeerDuringCall(
    NextPeerDuringCallRequested e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingInCall) return;
    final cur = state as SpeedNetworkingInCall;
    if (cur.isLeavingOrAdvancing || _isNextMatchInFlight) return;

    emit(cur.copyWith(isLeavingOrAdvancing: true));
    _finalizeActiveCallDuration(cur);
    _timers.stopAll();
    _activeCallExpiresAt = null;
    _lastCountedRoundChannelId = null;
    if (cur.match.channelId.isNotEmpty) {
      _connectedChannelIds.remove(cur.match.channelId);
    }
    await _leaveAgoraChannel();

    // Scenario A: navigate directly to next peer search without intermediate
    // Find Next Peer screen.
    await _fetchNextMatch(emit, fromManualFindNext: false);
  }

  Future<void> _onExtendCallRequested(
    ExtendCallRequested e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingInCall) return;
    final cur = state as SpeedNetworkingInCall;
    if (cur.isExtending ||
        cur.isLeavingOrAdvancing ||
        !cur.canExtend ||
        cur.extendCooldownSeconds > 0 ||
        cur.secondsRemaining <= 0) {
      return;
    }

    emit(cur.copyWith(isExtending: true));
    try {
      SpeedNetworkingMatchEntity? updatedMatch;
      try {
        updatedMatch = await submitMatchActionUseCase(
          eventId: _eventId,
          action: 'extend',
          peerId: cur.match.peer?.id ?? '',
          channelId: cur.match.channelId,
          matchId: cur.match.matchId,
          idempotencyKey:
              '${_eventId}_${cur.match.matchId ?? cur.match.channelId}_extend_${DateTime.now().millisecondsSinceEpoch}',
        );
      } catch (error) {
        // The plan allows no more: the call goes on, but is not made longer.
        if (ActivityLimitsService.isLimitError(error)) {
          final now = state;
          if (now is SpeedNetworkingInCall) {
            emit(now.copyWith(isExtending: false, canExtend: false));
          }
          return;
        }
        updatedMatch = null;
      }

      if (state is! SpeedNetworkingInCall) return;
      final latest = state as SpeedNetworkingInCall;

      if (updatedMatch == null) {
        // Fallback: If network failed or endpoint is not ready, extend local timer by 60s smoothly
        final fallbackSeconds = latest.secondsRemaining + 60;
        final fallbackExpiresAt = DateTime.now().add(
          Duration(seconds: fallbackSeconds),
        );
        _activeCallExpiresAt = fallbackExpiresAt;
        final newCount = latest.match.extendCount + 1;
        final maxLimit = latest.match.maxExtendLimit > 0
            ? latest.match.maxExtendLimit
            : 5;
        final nextCanExtend = newCount < maxLimit;
        final targetMatch = latest.match.copyWith(
          callExpiresAt: fallbackExpiresAt,
          remainingSeconds: fallbackSeconds,
          canExtend: nextCanExtend,
          extensionUsed: true,
          extendCount: newCount,
          maxExtendLimit: maxLimit,
        );
        emit(
          latest.copyWith(
            match: targetMatch,
            secondsRemaining: fallbackSeconds,
            callExpiresAt: fallbackExpiresAt,
            canExtend: nextCanExtend,
            isExtending: false,
            extendCooldownSeconds: 5,
            remoteUid: latest.remoteUid ?? _currentRemoteUid,
          ),
        );
        return;
      }

      if (updatedMatch.matchStatus == 'expired') {
        await _onRoundEnded(const RoundEnded(expiredNaturally: true), emit);
        return;
      }

      final serverRemaining = _resolveInitialCallSeconds(updatedMatch);
      final newRemaining = serverRemaining > latest.secondsRemaining
          ? serverRemaining
          : (serverRemaining > 0
                ? serverRemaining
                : latest.secondsRemaining + 60);
      final newExpiresAt =
          updatedMatch.callExpiresAt ??
          DateTime.now().add(Duration(seconds: newRemaining));

      _activeCallExpiresAt = newExpiresAt;

      final targetChannelId = (updatedMatch.channelId.isNotEmpty)
          ? updatedMatch.channelId
          : latest.match.channelId;
      final targetToken = (updatedMatch.agoraToken.isNotEmpty)
          ? updatedMatch.agoraToken
          : latest.match.agoraToken;

      final newCount = (updatedMatch.extendCount > latest.match.extendCount)
          ? updatedMatch.extendCount
          : latest.match.extendCount + 1;
      final maxLimit = updatedMatch.maxExtendLimit > 0
          ? updatedMatch.maxExtendLimit
          : latest.match.maxExtendLimit;
      final nextCanExtend = newCount < maxLimit;

      final targetMatch = latest.match.copyWith(
        channelId: targetChannelId,
        agoraToken: targetToken,
        callExpiresAt: newExpiresAt,
        remainingSeconds: newRemaining,
        canExtend: nextCanExtend,
        extensionUsed: true,
        extendCount: newCount,
        maxExtendLimit: maxLimit,
      );

      // If backend provisioned a different channel for the extended session, rejoin cleanly
      if (targetChannelId != _activeAgoraChannelId &&
          targetChannelId.isNotEmpty) {
        await _leaveAgoraChannel();
        await _joinAgoraChannel(targetMatch);
      }

      emit(
        latest.copyWith(
          match: targetMatch,
          secondsRemaining: newRemaining,
          callExpiresAt: newExpiresAt,
          canExtend: nextCanExtend,
          isExtending: false,
          extendCooldownSeconds: 5,
          remoteUid: latest.remoteUid ?? _currentRemoteUid,
        ),
      );
    } catch (_) {
      if (state is SpeedNetworkingInCall) {
        final latest = state as SpeedNetworkingInCall;
        final fallbackSeconds = latest.secondsRemaining + 60;
        final fallbackExpiresAt = DateTime.now().add(
          Duration(seconds: fallbackSeconds),
        );
        _activeCallExpiresAt = fallbackExpiresAt;
        final newCount = latest.match.extendCount + 1;
        final maxLimit = latest.match.maxExtendLimit > 0
            ? latest.match.maxExtendLimit
            : 5;
        final nextCanExtend = newCount < maxLimit;
        final targetMatch = latest.match.copyWith(
          callExpiresAt: fallbackExpiresAt,
          remainingSeconds: fallbackSeconds,
          canExtend: nextCanExtend,
          extensionUsed: true,
          extendCount: newCount,
          maxExtendLimit: maxLimit,
        );
        emit(
          latest.copyWith(
            match: targetMatch,
            secondsRemaining: fallbackSeconds,
            callExpiresAt: fallbackExpiresAt,
            canExtend: nextCanExtend,
            isExtending: false,
            extendCooldownSeconds: 5,
            remoteUid: latest.remoteUid ?? _currentRemoteUid,
          ),
        );
      }
    }
  }

  Future<void> _onStartBreak(
    StartBreak e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    _timers.stopAll();
    await _leaveAgoraChannel();
    final seconds = e.durationMinutes * 60;
    emit(
      SpeedNetworkingOnBreak(
        eventId: _eventId,
        secondsRemaining: seconds,
        totalDurationSeconds: seconds,
      ),
    );
    _timers.startBreakCountdown(() => add(const BreakTimerTicked()));
    _timers.startHeartbeat(
      () => add(const HeartbeatTriggered()),
      intervalSeconds: 3,
    );
  }

  void _onBreakTimerTick(
    BreakTimerTicked e,
    Emitter<SpeedNetworkingState> emit,
  ) {
    if (state is! SpeedNetworkingOnBreak) return;
    final cur = state as SpeedNetworkingOnBreak;
    if (cur.secondsRemaining > 1) {
      emit(cur.copyWith(secondsRemaining: cur.secondsRemaining - 1));
    } else {
      _timers.stopBreakCountdown();
      final peers = _buildInteractedPeers(null);
      emit(
        SpeedNetworkingRoundFinished(
          eventId: _eventId,
          lastMetPeer: peers.isNotEmpty ? peers.last : null,
          currentRound: peers.length,
          totalRounds: 0,
          interactedPeers: peers,
        ),
      );
    }
  }

  void _onEndBreakEarly(EndBreakEarly e, Emitter<SpeedNetworkingState> emit) {
    _timers.stopBreakCountdown();
    add(const NextMatchRequested());
  }

  Future<void> _onAcceptIncomingMatch(
    AcceptIncomingMatch e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingOnBreak) return;
    final cur = state as SpeedNetworkingOnBreak;
    _timers.stopBreakCountdown();
    if (cur.incomingMatch != null &&
        cur.incomingMatch!.channelId.isNotEmpty &&
        !_isMatchExcluded(cur.incomingMatch!)) {
      await _handleMatch(cur.incomingMatch!, emit);
    } else {
      add(const NextMatchRequested());
    }
  }

  void _onDeclineIncomingMatch(
    DeclineIncomingMatch e,
    Emitter<SpeedNetworkingState> emit,
  ) {
    if (state is! SpeedNetworkingOnBreak) return;
    final cur = state as SpeedNetworkingOnBreak;
    emit(cur.copyWith(clearIncoming: true));
  }

  Future<void> _onInCallSync(
    InCallSyncTriggered e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is! SpeedNetworkingInCall) return;
    try {
      final hb = await heartbeatUseCase(_eventId, userStatus: 'in_call');
      if (state is! SpeedNetworkingInCall) return;
      final cur = state as SpeedNetworkingInCall;

      // Self-healing: ensure Agora channel is connected if it failed or disconnected
      if (cur.match.channelId.isNotEmpty &&
          (_activeAgoraChannelId == null ||
              _activeAgoraChannelId != cur.match.channelId)) {
        try {
          await _joinAgoraChannel(cur.match);
        } catch (_) {}
      }

      // If remote UID was recorded by Agora callback after initial call state, update it
      if (cur.remoteUid == null && _currentRemoteUid != null) {
        emit(cur.copyWith(remoteUid: _currentRemoteUid));
      }

      if (hb.match == null) {
        if (!hb.hasActiveMatch) {
          // Backend finalized or expired the match.
          await _onRoundEnded(const RoundEnded(expiredNaturally: true), emit);
        }
        return;
      }

      final m = hb.match!;
      if (!m.isWaiting &&
          !m.isBreakRound &&
          !m.completed &&
          !m.hasMetAllPeers &&
          m.channelId.isNotEmpty &&
          m.channelId != cur.match.channelId &&
          !_isMatchExcluded(m)) {
        await _handleMatch(m, emit);
        return;
      }

      // Prevent stale heartbeat responses from reverting the countdown to an earlier expiry.
      if (m.callExpiresAt != null &&
          cur.callExpiresAt != null &&
          m.callExpiresAt!.isBefore(cur.callExpiresAt!)) {
        return;
      }

      final eventEnded = await _isEventEndedNow(match: m);
      final serverRemaining = _resolveInitialCallSeconds(m);
      if (m.isBreakRound ||
          m.matchStatus == 'completed' ||
          m.matchStatus == 'expired' ||
          (serverRemaining <= 0 && cur.secondsRemaining <= 0) ||
          eventEnded) {
        await _onRoundEnded(const RoundEnded(expiredNaturally: true), emit);
        return;
      }

      // Synchronize local countdown to server-authoritative timestamp if drifted > 2s
      // or when an extension pushes remaining time higher.
      final nextCanExtend = m.canExtend && (m.extendCount < m.maxExtendLimit);
      if (serverRemaining > cur.secondsRemaining ||
          ((serverRemaining - cur.secondsRemaining).abs() > 2 &&
              cur.secondsRemaining <= serverRemaining)) {
        final remainingToUse = serverRemaining;
        _activeCallExpiresAt = DateTime.now().add(
          Duration(seconds: remainingToUse),
        );
        emit(
          cur.copyWith(
            secondsRemaining: remainingToUse,
            callExpiresAt: m.callExpiresAt ?? _activeCallExpiresAt,
            canExtend: nextCanExtend,
            remoteUid: cur.remoteUid ?? _currentRemoteUid,
          ),
        );
      } else if (cur.canExtend != nextCanExtend) {
        emit(cur.copyWith(canExtend: nextCanExtend));
      }
    } catch (_) {}
  }

  void _onTimerTick(CallTimerTicked e, Emitter<SpeedNetworkingState> emit) {
    if (state is! SpeedNetworkingInCall) return;
    final cur = state as SpeedNetworkingInCall;
    _activeCallTickSeconds++;
    int remaining = cur.secondsRemaining - 1;
    if (_activeCallExpiresAt != null) {
      final wallRemaining = _activeCallExpiresAt!
          .difference(DateTime.now())
          .inSeconds;
      if (wallRemaining < remaining) {
        remaining = wallRemaining;
      }
    }
    final nextCooldown = cur.extendCooldownSeconds > 0
        ? cur.extendCooldownSeconds - 1
        : 0;
    if (remaining > 0) {
      emit(
        cur.copyWith(
          secondsRemaining: remaining,
          extendCooldownSeconds: nextCooldown,
        ),
      );
    } else {
      _activeCallTickSeconds = math.max(
        _activeCallTickSeconds,
        _activeCallInitialSeconds,
      );
      emit(cur.copyWith(secondsRemaining: 0));
      add(const RoundEnded(expiredNaturally: true));
    }
  }

  Future<void> _onAppLifecycleResumed(
    AppLifecycleResumed e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is SpeedNetworkingInCall) {
      final cur = state as SpeedNetworkingInCall;
      if (_activeCallExpiresAt != null) {
        final remaining = _activeCallExpiresAt!
            .difference(DateTime.now())
            .inSeconds;
        if (remaining <= 0) {
          add(const RoundEnded(expiredNaturally: true));
          return;
        }
        emit(cur.copyWith(secondsRemaining: remaining));
      }
      add(const InCallSyncTriggered());
    } else if (state is SpeedNetworkingWaitingRoom ||
        state is SpeedNetworkingMatchPreview) {
      add(const HeartbeatTriggered());
    }
  }

  Future<void> _onNextMatch(
    NextMatchRequested e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    final prevNextReq = state is SpeedNetworkingNextPeerRequired
        ? state as SpeedNetworkingNextPeerRequired
        : null;
    if (prevNextReq?.isSearching == true) return;
    await _fetchNextMatch(
      emit,
      fromManualFindNext: prevNextReq != null,
      prevNextReq: prevNextReq,
    );
  }

  Future<void> _fetchNextMatch(
    Emitter<SpeedNetworkingState> emit, {
    required bool fromManualFindNext,
    SpeedNetworkingNextPeerRequired? prevNextReq,
  }) async {
    if (_isNextMatchInFlight) return;
    _isNextMatchInFlight = true;

    _timers.stopAll();
    await _leaveAgoraChannel();

    if (prevNextReq != null) {
      emit(prevNextReq.copyWith(isSearching: true, clearError: true));
    } else {
      emit(const SpeedNetworkingLoading(message: 'Finding your next peer...'));
    }

    try {
      final nextMatch = await nextMatchUseCase(_eventId);
      await _handleMatch(
        nextMatch,
        emit,
        fromManualFindNext: fromManualFindNext,
      );
    } catch (err) {
      final eventEnded = await _isEventEndedNow();
      final localPeers = _buildInteractedPeers(null);
      if (eventEnded) {
        if (localPeers.isNotEmpty) {
          await _emitCompletedWithSummary(
            emit,
            fallbackMessage:
                'All Speed Networking rounds have concluded. Great conversations and connections made!',
            initialRounds: localPeers.length,
            localPeers: localPeers,
          );
        } else {
          emit(
            SpeedNetworkingCompleted(
              eventId: _eventId,
              message: 'This Speed Networking event has concluded.',
              roundsCompleted: 0,
              interactedPeers: const [],
            ),
          );
        }
        return;
      }

      final isNoMatchError =
          (err is DioException && err.response?.statusCode == 404) ||
          err.toString().toLowerCase().contains('no available') ||
          err.toString().toLowerCase().contains('no peer') ||
          err.toString().toLowerCase().contains('no match');

      if (prevNextReq != null) {
        emit(
          SpeedNetworkingNextPeerRequired(
            eventId: _eventId,
            reason: isNoMatchError
                ? NextPeerRequiredReason.noPeersAvailable
                : prevNextReq.reason,
            previousPeerName: prevNextReq.previousPeerName,
            noPeersAvailable: isNoMatchError,
            errorMessage: isNoMatchError
                ? null
                : 'Connection interrupted. Please check your internet and try again.',
            isSearching: false,
          ),
        );
      } else if (isNoMatchError || localPeers.isNotEmpty) {
        _enterWaitingRoomForNextPeer(emit);
      } else {
        emit(SpeedNetworkingError(message: err.toString(), eventId: _eventId));
      }
    } finally {
      _isNextMatchInFlight = false;
    }
  }

  Future<void> _onLeave(
    LeaveSpeedNetworkingSession e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    if (state is SpeedNetworkingInCall) {
      _finalizeActiveCallDuration(state as SpeedNetworkingInCall);
    }
    _timers.stopAll();
    _activeCallExpiresAt = null;
    await _leaveAgoraChannel();
    try {
      await leaveUseCase(_eventId);
    } catch (_) {}

    if (!e.showSummary) {
      emit(SpeedNetworkingMeetingLeft(eventId: _eventId));
      return;
    }

    final localPeers = _buildInteractedPeers(null);
    await _emitCompletedWithSummary(
      emit,
      fallbackMessage:
          'All Speed Networking rounds have concluded. Great conversations and connections made!',
      initialRounds: localPeers.length,
      localPeers: localPeers,
      showLoadingFirst: true,
    );
  }

  Future<void> _onRetrySummary(
    RetrySummaryRequested e,
    Emitter<SpeedNetworkingState> emit,
  ) async {
    final localPeers = _buildInteractedPeers(null);
    await _emitCompletedWithSummary(
      emit,
      fallbackMessage:
          'All Speed Networking rounds have concluded. Great conversations and connections made!',
      initialRounds: localPeers.length,
      localPeers: localPeers,
      showLoadingFirst: true,
    );
  }

  @override
  Future<void> close() {
    _timers.stopAll();
    coordinator.dispose();
    return super.close();
  }
}
