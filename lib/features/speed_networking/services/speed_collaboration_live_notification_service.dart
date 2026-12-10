import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/cache/app_cache_keys.dart';
import '../../../core/cache/cache_store.dart';
import '../../../core/cache/hive_cache_store.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/deep_link_service.dart';
import '../../../core/services/local_notification_service.dart';
import '../domain/entities/speed_networking_event_entity.dart';
import '../domain/usecases/get_active_speed_networking_event_usecase.dart';

/// Server-decided state of the pinned notification
/// (`GET /speed-networking/sticky-notification`).
class _StickyState {
  final bool show;
  final bool isLive;
  final bool isRegistered;
  final String eventId;
  final String title;
  final DateTime? targetTime;

  const _StickyState({
    required this.show,
    required this.isLive,
    required this.isRegistered,
    required this.eventId,
    required this.title,
    required this.targetTime,
  });

  factory _StickyState.fromJson(Map<String, dynamic> json) {
    final state = json['state']?.toString().toLowerCase() ?? '';
    return _StickyState(
      show: json['show'] == true && state != 'none',
      isLive: json['is_live'] == true || state == 'live',
      isRegistered: json['is_registered'] == true,
      eventId: json['event_id']?.toString().trim() ?? '',
      title: json['title']?.toString().trim() ?? '',
      targetTime: DateTime.tryParse(
        json['countdown_target_time']?.toString() ?? '',
      )?.toLocal(),
    );
  }
}

/// Manages the sticky Speed Networking LIVE experience across all platforms:
/// - Android: Persistent ongoing sticky notification with live countdown until event ends.
/// - iOS (16.1+): ActivityKit Live Activity + Dynamic Island pinned on Lock Screen & top pill.
/// - In-App: Reactive [liveEventNotifier] driving a slim sticky live bar (hidden while in call).
/// - Background/Terminated: Responds to FCM live start/end payloads and syncs iOS Live Activity
///   push tokens with the backend so remote APNs liveactivity pushes can start/end it anytime.
class SpeedCollaborationLiveNotificationService with WidgetsBindingObserver {
  SpeedCollaborationLiveNotificationService._();
  static final SpeedCollaborationLiveNotificationService instance =
      SpeedCollaborationLiveNotificationService._();

  static const MethodChannel _iosLiveActivityChannel = MethodChannel(
    'com.peers.peersunity/speed_collab_live_activity',
  );

  /// FCM / push payload `type` values recognized as Speed Networking live triggers.
  static const Set<String> liveStartTypes = {
    'speed_collaboration_live',
    'speed_collab_live_start',
    'speed_networking_live',
    'speed_networking_live_start',
  };

  static const Set<String> liveEndTypes = {
    'speed_collaboration_ended',
    'speed_collab_live_end',
    'speed_networking_ended',
    'speed_networking_live_end',
  };

  GetActiveSpeedNetworkingEventUseCase? _getActiveEventUseCase;
  DioClient? _dioClient;
  CacheStore? _cacheStore;

  Timer? _pollTimer;
  Timer? _exactStartTimer;
  Timer? _exactEndTimer;
  bool _isInitialized = false;
  bool _isObserverRegistered = false;
  bool _isSyncing = false;
  _StickyState? _lastSticky;
  bool _refreshUpcomingOnNextShow = false;
  bool _isAppInForeground = true;
  DateTime? _lastResumeSyncAt;
  String? _activeNotificationEventId;
  String? _activeNotificationTitle;
  int? _activeNotificationEndTimeMs;
  bool? _activeNotificationIsLive;
  bool? _activeNotificationIsRegistered;
  String? _iosFallbackNotifiedEventId;
  String? _lastSyncedLiveActivityToken;
  String? _lastSyncedPushToStartToken;
  String? _pendingPushToStartToken;
  String? _pendingActivityUpdateToken;
  String? _pendingActivityUpdateEventId;
  final AudioPlayer _liveSoundPlayer = AudioPlayer();
  final Set<String> _playedLiveStartSoundEventIds = <String>{};

  /// Currently live Speed Networking event (null when no event is live).
  final ValueNotifier<SpeedNetworkingEventEntity?> liveEventNotifier =
      ValueNotifier<SpeedNetworkingEventEntity?>(null);

  /// True while the user is actively on the Speed Networking call/lobby screen
  /// so the in-app sticky bar stays out of their way.
  final ValueNotifier<bool> isInsideSpeedCollabNotifier = ValueNotifier<bool>(
    false,
  );

  SpeedNetworkingEventEntity? get currentLiveEvent => liveEventNotifier.value;

  Future<void> initialize({
    required GetActiveSpeedNetworkingEventUseCase getActiveEventUseCase,
    required DioClient dioClient,
    required CacheStore cacheStore,
  }) async {
    _getActiveEventUseCase = getActiveEventUseCase;
    _dioClient = dioClient;
    _cacheStore = cacheStore;

    if (!_isObserverRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _isObserverRegistered = true;
    }

    if (!_isInitialized) {
      _isInitialized = true;
      _setupIosChannelCallbacks();
      _startPeriodicPolling();
    }

    // Request iOS push-to-start token (iOS 17.2+) & check active event immediately.
    if (!kIsWeb && Platform.isIOS) {
      _registerIosPushToStartToken();
    }
    unawaited(syncActiveEvent());
  }

  void _setupIosChannelCallbacks() {
    if (kIsWeb || !Platform.isIOS) return;
    _iosLiveActivityChannel.setMethodCallHandler((call) async {
      final args = call.arguments is Map
          ? Map<String, dynamic>.from(call.arguments as Map)
          : <String, dynamic>{};
      switch (call.method) {
        case 'onPushToStartToken':
          final token = args['token']?.toString().trim() ?? '';
          if (token.isNotEmpty) {
            await _syncIosLiveActivityTokenToBackend(
              token: token,
              tokenType: 'push_to_start',
            );
          }
          break;
        case 'onActivityPushToken':
          final token = args['token']?.toString().trim() ?? '';
          final eventId = args['event_id']?.toString().trim();
          if (token.isNotEmpty) {
            await _syncIosLiveActivityTokenToBackend(
              token: token,
              tokenType: 'activity_update',
              eventId: eventId,
            );
          }
          break;
      }
    });
  }

  Future<void> _registerIosPushToStartToken() async {
    try {
      final token = await _iosLiveActivityChannel.invokeMethod<String>(
        'observePushToStartToken',
      );
      if (token != null && token.trim().isNotEmpty) {
        await _syncIosLiveActivityTokenToBackend(
          token: token.trim(),
          tokenType: 'push_to_start',
        );
      }
    } catch (e) {
      debugPrint(
        '[SpeedCollabLiveNotif] iOS push-to-start observer note: $e',
      );
    }
  }

  Future<void> _syncIosLiveActivityTokenToBackend({
    required String token,
    required String tokenType,
    String? eventId,
  }) async {
    if (_dioClient == null) return;
    if (tokenType == 'push_to_start' && token == _lastSyncedPushToStartToken) {
      return;
    }
    if (tokenType == 'activity_update' &&
        token == _lastSyncedLiveActivityToken) {
      return;
    }

    try {
      final store = _cacheStore ?? HiveCacheStore();
      final authToken = await store.get<String>(
        AppCacheBoxes.authBox,
        AppCacheKeys.authToken,
      );
      if (authToken == null || authToken.trim().isEmpty) {
        if (tokenType == 'push_to_start') {
          _pendingPushToStartToken = token;
        } else {
          _pendingActivityUpdateToken = token;
          _pendingActivityUpdateEventId = eventId;
        }
        return;
      }

      final payload = <String, dynamic>{
        'platform': 'ios',
        'live_activity_token_type': tokenType,
        if (tokenType == 'push_to_start')
          'live_activity_push_to_start_token': token
        else
          'live_activity_token': token,
        if (eventId != null && eventId.isNotEmpty) 'event_id': eventId,
      };

      await _dioClient!.dio.post(
        ApiEndpoints.pushTokenRegistration,
        data: payload,
      );

      if (tokenType == 'push_to_start') {
        _lastSyncedPushToStartToken = token;
        _pendingPushToStartToken = null;
      } else {
        _lastSyncedLiveActivityToken = token;
        _pendingActivityUpdateToken = null;
        _pendingActivityUpdateEventId = null;
      }
      debugPrint(
        '[SpeedCollabLiveNotif] Synced iOS Live Activity $tokenType token.',
      );
    } catch (e) {
      debugPrint(
        '[SpeedCollabLiveNotif] Live Activity token sync note ($tokenType): $e',
      );
    }
  }

  /// Flushes any cached iOS Live Activity push tokens that arrived before login.
  Future<void> syncPendingIosTokens() async {
    if (kIsWeb || !Platform.isIOS) return;
    final pts = _pendingPushToStartToken;
    if (pts != null && pts.isNotEmpty && pts != _lastSyncedPushToStartToken) {
      await _syncIosLiveActivityTokenToBackend(
        token: pts,
        tokenType: 'push_to_start',
      );
    }
    final act = _pendingActivityUpdateToken;
    if (act != null && act.isNotEmpty && act != _lastSyncedLiveActivityToken) {
      await _syncIosLiveActivityTokenToBackend(
        token: act,
        tokenType: 'activity_update',
        eventId: _pendingActivityUpdateEventId,
      );
    }
  }

  void _startPeriodicPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (_isAppInForeground) {
        unawaited(syncActiveEvent());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppInForeground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      _refreshUpcomingOnNextShow = true;
      final now = DateTime.now();
      if (_lastResumeSyncAt == null ||
          now.difference(_lastResumeSyncAt!) >= const Duration(seconds: 15)) {
        _lastResumeSyncAt = now;
        unawaited(syncActiveEvent());
      }
    }
  }

  void setInsideSpeedCollaboration(bool isInside) {
    if (isInsideSpeedCollabNotifier.value != isInside) {
      isInsideSpeedCollabNotifier.value = isInside;
    }
  }

  /// Queries the backend for the currently active Speed Networking event
  /// and starts/updates or clears the sticky notification + Live Activity.
  Future<void> syncActiveEvent() async {
    final useCase = _getActiveEventUseCase;
    if (useCase == null || _isSyncing) return;
    _isSyncing = true;

    try {
      final store = _cacheStore ?? HiveCacheStore();
      final authToken = await store.get<String>(
        AppCacheBoxes.authBox,
        AppCacheKeys.authToken,
      );
      if (authToken == null || authToken.trim().isEmpty) {
        await clearLiveStickyNotification();
        return;
      }

      if (!kIsWeb && Platform.isIOS) {
        unawaited(syncPendingIosTokens());
      }

      // Sticky state comes from its own backend endpoint (server decides
      // LIVE vs TODAY and whether to show). null => endpoint unavailable, so the
      // legacy client-side rules below keep working unchanged.
      final stickyFuture = _fetchStickyState();
      final event = await useCase().timeout(const Duration(seconds: 8));
      _lastSticky = await stickyFuture;

      final sticky = _lastSticky;
      if (event == null && sticky != null && sticky.show) {
        // Server wants a sticky even though the active-event API returned none.
        _exactStartTimer?.cancel();
        _exactEndTimer?.cancel();
        await _showOrUpdateLiveSticky(
          eventId: sticky.eventId,
          title: sticky.title,
          isLive: sticky.isLive,
          isRegistered: sticky.isRegistered,
        );
        return;
      }
      await applyEventState(event);
    } catch (e) {
      debugPrint('[SpeedCollabLiveNotif] syncActiveEvent note: $e');
    } finally {
      _isSyncing = false;
    }
  }

  /// Fetches the server-decided sticky state. Returns null when the endpoint is
  /// unavailable (old backend / network error) so callers fall back to legacy.
  Future<_StickyState?> _fetchStickyState() async {
    final dio = _dioClient?.dio;
    if (dio == null) return null;
    try {
      final res = await dio
          .get(
            ApiEndpoints.speedNetworkingStickyNotification,
            queryParameters: {'_t': DateTime.now().millisecondsSinceEpoch},
          )
          .timeout(const Duration(seconds: 8));
      final body = res.data;
      if (body is! Map) return null;
      final data = body['data'];
      if (data is! Map) return null;
      return _StickyState.fromJson(Map<String, dynamic>.from(data));
    } catch (e) {
      debugPrint('[SpeedCollabLiveNotif] sticky endpoint fallback: $e');
      return null;
    }
  }

  bool _isSameLocalDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }

  /// Updates the active sticky notification & banner immediately after registration.
  Future<void> markEventRegistered(String eventId) async {
    final current = liveEventNotifier.value;
    if (current != null && current.id == eventId && !current.isRegistered) {
      await applyEventState(current.copyWith(isRegistered: true));
    } else {
      unawaited(syncActiveEvent());
    }
  }

  /// Evaluates [event] and transitions sticky notification / Live Activity state.
  Future<void> applyEventState(SpeedNetworkingEventEntity? event) async {
    _exactStartTimer?.cancel();
    _exactEndTimer?.cancel();

    if (event == null || event.isEndedByTimeOrStatus) {
      await clearLiveStickyNotification();
      return;
    }

    final cleanTitle = event.title.trim().isNotEmpty
        ? event.title.trim()
        : 'Speed Networking';

    if (event.isStartedByTime) {
      liveEventNotifier.value = event;
      unawaited(_playLiveStartedVoiceOnce(event.id));
      await _showOrUpdateLiveSticky(
        eventId: event.id,
        title: cleanTitle,
        endTime: event.endDateTime,
        participantsCount: event.participantsCount,
        isLive: true,
        isRegistered: event.isRegistered,
      );

      // Schedule exact auto-clear the moment the event ends.
      final end = event.endDateTime;
      if (end != null) {
        final remaining = end.difference(DateTime.now());
        if (remaining > Duration.zero) {
          _exactEndTimer = Timer(remaining + const Duration(seconds: 2), () {
            unawaited(clearLiveStickyNotification());
          });
        }
      }
      return;
    }

    // Same-day upcoming event: show from start of day with countdown + Register / Registered
    final start = event.startDateTime;
    final now = DateTime.now();
    if (start != null && _isSameLocalDay(start, now) && start.isAfter(now)) {
      liveEventNotifier.value = event;
      await _showOrUpdateLiveSticky(
        eventId: event.id,
        title: cleanTitle,
        endTime: start,
        participantsCount: event.participantsCount,
        isLive: false,
        isRegistered: event.isRegistered,
      );

      final untilStart = start.difference(now);
      if (untilStart <= const Duration(hours: 24)) {
        // Re-sync from the server at the exact start so the sticky flips to
        // LIVE using fresh server state (not stale upcoming state).
        _exactStartTimer = Timer(untilStart + const Duration(seconds: 1), () {
          unawaited(syncActiveEvent());
        });
      }
      return;
    }

    // Event is on a future day — keep sticky clear until that day starts
    // (unless the server explicitly says to show it).
    if (_lastSticky?.show == true) {
      await _showOrUpdateLiveSticky(
        eventId: event.id,
        title: cleanTitle,
        participantsCount: event.participantsCount,
        isLive: false,
        isRegistered: event.isRegistered,
      );
      return;
    }
    if (liveEventNotifier.value != null || _activeNotificationEventId != null) {
      await clearLiveStickyNotification();
    }
  }

  /// Handles foreground or background FCM payloads for Speed Networking live
  /// start/end events. Safe to call from both main isolate & background isolate.
  static Future<bool> handleRemoteLiveEventPayload(
    Map<String, dynamic> data, {
    bool isBackgroundIsolate = false,
    bool suppressInAppSound = false,
  }) async {
    final type = (data['type'] ??
            data['notification_type'] ??
            data['event_type'] ??
            '')
        .toString()
        .toLowerCase()
        .trim();

    if (liveEndTypes.contains(type)) {
      await LocalNotificationService.instance.init(
        requestPermissions: !isBackgroundIsolate,
      );
      await LocalNotificationService.instance
          .cancelSpeedCollaborationLiveNotification();
      if (!isBackgroundIsolate) {
        await instance.clearLiveStickyNotification();
      }
      return true;
    }

    if (liveStartTypes.contains(type)) {
      final eventId =
          (data['event_id'] ?? data['eventId'] ?? data['id'] ?? '').toString().trim();
      final title = (data['event_title'] ??
              data['title'] ??
              'Speed Networking')
          .toString()
          .trim();
      final endTimeRaw =
          (data['end_time'] ?? data['scheduled_end_time'] ?? data['endTime'])
              ?.toString();
      final endTime = _parseEndTime(endTimeRaw);
      final participants =
          int.tryParse((data['participants_count'] ?? '0').toString()) ?? 0;

      final effectiveTitle =
          title.isNotEmpty ? title : 'Speed Networking';

      if (!isBackgroundIsolate && eventId.isNotEmpty) {
        if (suppressInAppSound) {
          instance._playedLiveStartSoundEventIds.add(eventId);
        } else {
          unawaited(instance._playLiveStartedVoiceOnce(eventId));
        }
      }

      if (!kIsWeb && Platform.isIOS && !isBackgroundIsolate) {
        final startedLiveActivity = await instance._showOrUpdateIosLiveActivity(
          eventId: eventId,
          title: effectiveTitle,
          endTime: endTime,
          participantsCount: participants,
        );
        if (!startedLiveActivity) {
          await LocalNotificationService.instance.init(
            requestPermissions: true,
          );
          await LocalNotificationService.instance
              .showSpeedCollaborationLiveStickyNotification(
                eventId: eventId,
                title: effectiveTitle,
                endTime: endTime,
                isBackgroundIsolate: false,
                silent: instance._isAppInForeground,
              );
          instance._iosFallbackNotifiedEventId = eventId;
        }
        unawaited(instance.syncActiveEvent());
        return true;
      }

      await LocalNotificationService.instance.init(
        requestPermissions: !isBackgroundIsolate,
      );
      await LocalNotificationService.instance
          .showSpeedCollaborationLiveStickyNotification(
            eventId: eventId,
            title: effectiveTitle,
            endTime: endTime,
            isBackgroundIsolate: isBackgroundIsolate,
            silent: !isBackgroundIsolate && instance._isAppInForeground,
          );

      if (!isBackgroundIsolate) {
        unawaited(instance.syncActiveEvent());
      }
      return true;
    }

    return false;
  }

  static DateTime? _parseEndTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final epoch = int.tryParse(trimmed);
    if (epoch != null) {
      // Distinguish seconds vs milliseconds
      final ms = epoch > 100000000000 ? epoch : epoch * 1000;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return DateTime.tryParse(trimmed)?.toLocal();
  }

  Future<void> _showOrUpdateLiveSticky({
    required String eventId,
    required String title,
    DateTime? endTime,
    int participantsCount = 0,
    bool isLive = true,
    bool isRegistered = false,
  }) async {
    // Server-driven override: the sticky endpoint decides visibility, LIVE vs
    // TODAY, label target time and registration state.
    final sticky = _lastSticky;
    if (sticky != null) {
      if (!sticky.show) {
        await _clearSystemStickyOnly();
        return;
      }
      if (sticky.eventId.isNotEmpty) eventId = sticky.eventId;
      if (sticky.title.isNotEmpty) title = sticky.title;
      isLive = sticky.isLive;
      isRegistered = sticky.isRegistered;
      endTime = sticky.targetTime ?? endTime;
    }

    // Older native Android builds can re-post an upcoming sticky as "LIVE NOW"
    // after a swipe. On app resume, rebuild upcoming stickies from scratch.
    if (_refreshUpcomingOnNextShow &&
        !isLive &&
        !kIsWeb &&
        Platform.isAndroid) {
      _refreshUpcomingOnNextShow = false;
      try {
        await LocalNotificationService.instance
            .cancelSpeedCollaborationLiveNotification();
      } catch (_) {}
      _activeNotificationEventId = null;
    }

    final endMs = endTime?.millisecondsSinceEpoch ?? 0;
    final isSameEvent = _activeNotificationEventId == eventId;
    final transitionedToLive =
        isSameEvent && _activeNotificationIsLive == false && isLive;
    final isSameDetails =
        isSameEvent &&
        _activeNotificationTitle == title &&
        _activeNotificationIsLive == isLive &&
        _activeNotificationIsRegistered == isRegistered &&
        (_activeNotificationEndTimeMs == null
            ? endMs == 0
            : (endMs - _activeNotificationEndTimeMs!).abs() < 15000);

    _activeNotificationEventId = eventId;
    _activeNotificationTitle = title;
    _activeNotificationEndTimeMs = endMs;
    _activeNotificationIsLive = isLive;
    _activeNotificationIsRegistered = isRegistered;

    // 1. Android: Persistent ongoing sticky notification with live countdown
    if (!kIsWeb && Platform.isAndroid && !isSameDetails) {
      await LocalNotificationService.instance.init();
      await LocalNotificationService.instance
          .showSpeedCollaborationLiveStickyNotification(
            eventId: eventId,
            title: title,
            endTime: endTime,
            silent: _isAppInForeground || !isLive || (isSameEvent && !transitionedToLive),
            isLive: isLive,
            isRegistered: isRegistered,
          );
    }

    // 2. iOS 16.1+: ActivityKit Live Activity (Lock Screen + Dynamic Island)
    if (!kIsWeb && Platform.isIOS) {
      final startedLiveActivity = await _showOrUpdateIosLiveActivity(
        eventId: eventId,
        title: title,
        endTime: endTime,
        participantsCount: participantsCount,
        isLive: isLive,
        isRegistered: isRegistered,
      );
      if (!startedLiveActivity &&
          (_iosFallbackNotifiedEventId != eventId || !isSameDetails)) {
        _iosFallbackNotifiedEventId = eventId;
        await LocalNotificationService.instance.init();
        await LocalNotificationService.instance
            .showSpeedCollaborationLiveStickyNotification(
              eventId: eventId,
              title: title,
              endTime: endTime,
              silent: _isAppInForeground || !isLive || (isSameEvent && !transitionedToLive),
              isLive: isLive,
              isRegistered: isRegistered,
            );
      }
    }
  }

  Future<bool> _showOrUpdateIosLiveActivity({
    required String eventId,
    required String title,
    DateTime? endTime,
    int participantsCount = 0,
    bool isLive = true,
    bool isRegistered = false,
  }) async {
    if (kIsWeb || !Platform.isIOS) return false;
    try {
      final effectiveEnd =
          endTime ?? DateTime.now().add(const Duration(minutes: 60));
      final started = await _iosLiveActivityChannel.invokeMethod<bool>(
        'startOrUpdate',
        {
          'event_id': eventId,
          'event_title': title,
          'status_text': isLive ? 'LIVE NOW' : 'TODAY',
          'end_time_epoch_seconds': effectiveEnd.millisecondsSinceEpoch ~/ 1000,
          'participants_count': participantsCount,
          'is_live': isLive,
          'is_registered': isRegistered,
          'deep_link_url': eventId.isNotEmpty
              ? 'peersunity://speed-collaboration?event_id=$eventId'
              : 'peersunity://speed-collaboration',
        },
      );
      return started == true;
    } catch (e) {
      debugPrint('[SpeedCollabLiveNotif] iOS Live Activity start note: $e');
      return false;
    }
  }

  /// Removes the Android notification / iOS Live Activity without touching the
  /// in-app banner state ([liveEventNotifier]).
  Future<void> _clearSystemStickyOnly() async {
    final hadActive = _activeNotificationEventId != null;
    _activeNotificationEventId = null;
    _activeNotificationTitle = null;
    _activeNotificationEndTimeMs = null;
    _activeNotificationIsLive = null;
    _activeNotificationIsRegistered = null;
    _iosFallbackNotifiedEventId = null;
    if (kIsWeb) return;
    // Always cancel on Android: a stale notification may exist from before the
    // app restarted, and cancel also resets the native re-pin state.
    if (Platform.isAndroid || hadActive) {
      try {
        await LocalNotificationService.instance
            .cancelSpeedCollaborationLiveNotification();
      } catch (_) {}
    }
    if (Platform.isIOS && hadActive) {
      try {
        await _iosLiveActivityChannel.invokeMethod('end');
      } catch (_) {}
    }
  }

  /// Clears Android sticky notification, iOS Live Activity, and in-app banner.
  Future<void> clearLiveStickyNotification() async {
    _exactEndTimer?.cancel();
    _activeNotificationEventId = null;
    _activeNotificationTitle = null;
    _activeNotificationEndTimeMs = null;
    _activeNotificationIsLive = null;
    _activeNotificationIsRegistered = null;
    _iosFallbackNotifiedEventId = null;
    if (liveEventNotifier.value != null) {
      liveEventNotifier.value = null;
    }

    if (!kIsWeb && Platform.isAndroid) {
      try {
        await LocalNotificationService.instance
            .cancelSpeedCollaborationLiveNotification();
      } catch (_) {}
    }

    if (!kIsWeb && Platform.isIOS) {
      try {
        await _iosLiveActivityChannel.invokeMethod('end');
      } catch (e) {
        debugPrint('[SpeedCollabLiveNotif] iOS Live Activity end note: $e');
      }
      try {
        await LocalNotificationService.instance
            .cancelSpeedCollaborationLiveNotification();
      } catch (_) {}
    }
  }

  /// Plays the "Speed networking has started!" voice alert once per live event
  /// while the app is in the foreground.
  Future<void> _playLiveStartedVoiceOnce(String eventId) async {
    final cleanId = eventId.trim();
    if (cleanId.isEmpty || kIsWeb || !_isAppInForeground) return;
    if (!_playedLiveStartSoundEventIds.add(cleanId)) return;

    try {
      await _liveSoundPlayer.stop();
      await _liveSoundPlayer.play(
        AssetSource('sounds/speed_networking_started.mp3'),
      );
    } catch (e) {
      debugPrint('[SpeedCollabLiveNotif] live sound play note: $e');
    }
  }

  /// Navigates to the active Speed Networking event or lobby.
  void openLiveEvent([BuildContext? explicitContext, String? explicitEventId]) {
    final nav = DeepLinkService.instance.navigatorKey.currentState ??
        (explicitContext != null ? Navigator.of(explicitContext) : null);
    if (nav == null) return;

    final live = currentLiveEvent;
    final targetId = (explicitEventId != null && explicitEventId.trim().isNotEmpty)
        ? explicitEventId.trim()
        : (live?.id.trim() ?? '');

    if (targetId.isNotEmpty) {
      nav.pushNamed(
        AppRoutes.speedNetworkingEventDetails,
        arguments: {
          'eventId': targetId,
          if (live != null && live.id == targetId) 'event': live,
        },
      );
    } else {
      nav.pushNamed(AppRoutes.speedNetworkingLobby);
    }
  }

  void dispose() {
    _pollTimer?.cancel();
    _exactStartTimer?.cancel();
    _exactEndTimer?.cancel();
    unawaited(_liveSoundPlayer.dispose());
    if (_isObserverRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _isObserverRegistered = false;
    }
  }
}
