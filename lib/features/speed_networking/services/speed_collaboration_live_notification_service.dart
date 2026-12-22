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
/// (`GET /speed-networking/sticky-notification`). The app only renders it.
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
        (json['target_time'] ?? json['countdown_target_time'])?.toString() ??
            '',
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
  Timer? _resyncTimer;
  bool _isInitialized = false;
  bool _isObserverRegistered = false;
  bool _isSyncing = false;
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
      debugPrint('[SpeedCollabLiveNotif] iOS push-to-start observer note: $e');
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

  /// Syncs two things from the backend:
  /// - the active event, which drives the in-app banner only;
  /// - the sticky-notification state (`/speed-networking/sticky-notification`),
  ///   which fully decides the system notification / Live Activity.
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

      final event = await useCase().timeout(const Duration(seconds: 8));
      _updateBanner(event);

      final sticky = await _fetchStickyState();
      await _applyStickyState(sticky, event);
    } catch (e) {
      debugPrint('[SpeedCollabLiveNotif] syncActiveEvent note: $e');
    } finally {
      _isSyncing = false;
    }
  }

  Future<_StickyState> _fetchStickyState() async {
    final res = await _dioClient!.dio
        .get(
          ApiEndpoints.speedNetworkingStickyNotification,
          queryParameters: {'_t': DateTime.now().millisecondsSinceEpoch},
        )
        .timeout(const Duration(seconds: 8));
    final body = res.data;
    final data = body is Map ? body['data'] : null;
    return _StickyState.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }

  /// Lets in-app widgets refresh the banner from an event they already hold
  /// (no network call). The system notification is still server-driven.
  void updateBannerFromEvent(SpeedNetworkingEventEntity? event) =>
      _updateBanner(event);

  /// In-app banner state only (the system notification is driven by the server).
  void _updateBanner(SpeedNetworkingEventEntity? event) {
    if (event == null || event.isEndedByTimeOrStatus) {
      if (liveEventNotifier.value != null) liveEventNotifier.value = null;
      return;
    }
    if (event.isStartedByTime) {
      liveEventNotifier.value = event;
      unawaited(
        _playLiveStartedVoiceOnce(event.id, startedAt: event.startDateTime),
      );
      return;
    }
    final start = event.startDateTime;
    final now = DateTime.now();
    final isTodayUpcoming =
        start != null && start.isAfter(now) && _isSameLocalDay(start, now);
    if (isTodayUpcoming) {
      liveEventNotifier.value = event;
    } else if (liveEventNotifier.value != null) {
      liveEventNotifier.value = null;
    }
  }

  bool _isSameLocalDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }

  /// Shows, updates or clears the system notification exactly as the server says,
  /// and schedules one re-sync for the moment the state changes (start / end).
  Future<void> _applyStickyState(
    _StickyState sticky,
    SpeedNetworkingEventEntity? event,
  ) async {
    _resyncTimer?.cancel();

    if (!sticky.show) {
      await _clearSystemSticky();
      return;
    }

    unawaited(_syncStartAlert(sticky, event));

    await _showOrUpdateLiveSticky(
      eventId: sticky.eventId,
      title: sticky.title,
      endTime: sticky.targetTime,
      participantsCount: event?.participantsCount ?? 0,
      isLive: sticky.isLive,
      isRegistered: sticky.isRegistered,
    );

    final target = sticky.targetTime;
    if (target != null) {
      final wait = target.difference(DateTime.now());
      if (wait > Duration.zero) {
        _resyncTimer = Timer(wait + const Duration(seconds: 1), () {
          unawaited(syncActiveEvent());
        });
      }
    }
  }

  /// Keeps a phone-side alert armed for the start time of an upcoming event so
  /// the start sound and pinned notification still appear when the app is
  /// terminated and no push arrives. Removed again once the event is live.
  Future<void> _syncStartAlert(
    _StickyState sticky,
    SpeedNetworkingEventEntity? event,
  ) async {
    final notifications = LocalNotificationService.instance;
    final startAt = sticky.targetTime;
    if (sticky.isLive || startAt == null || !startAt.isAfter(DateTime.now())) {
      await notifications.cancelSpeedCollaborationStartAlert();
      return;
    }
    await notifications.scheduleSpeedCollaborationStartAlert(
      eventId: sticky.eventId,
      title: sticky.title,
      startAt: startAt,
      endAt: event != null && event.id == sticky.eventId
          ? event.endDateTime
          : null,
    );
  }

  /// Refreshes the notification right after the user registers.
  Future<void> markEventRegistered(String eventId) => syncActiveEvent();

  /// Handles foreground or background FCM payloads for Speed Networking live
  /// start/end events. Safe to call from both main isolate & background isolate.
  static Future<bool> handleRemoteLiveEventPayload(
    Map<String, dynamic> data, {
    bool isBackgroundIsolate = false,
    bool suppressInAppSound = false,
  }) async {
    final type =
        (data['type'] ?? data['notification_type'] ?? data['event_type'] ?? '')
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
      final eventId = (data['event_id'] ?? data['eventId'] ?? data['id'] ?? '')
          .toString()
          .trim();
      final title = (data['event_title'] ?? data['title'] ?? 'Speed Networking')
          .toString()
          .trim();
      final endTimeRaw =
          (data['end_time'] ?? data['scheduled_end_time'] ?? data['endTime'])
              ?.toString();
      final endTime = _parseEndTime(endTimeRaw);
      final participants =
          int.tryParse((data['participants_count'] ?? '0').toString()) ?? 0;

      final effectiveTitle = title.isNotEmpty ? title : 'Speed Networking';
      final stateStr = (data['state'] ?? '').toString().toLowerCase().trim();
      final isLiveRaw = (data['is_live'] ?? data['isLive'] ?? '')
          .toString()
          .toLowerCase()
          .trim();
      final isLive = stateStr == 'upcoming'
          ? false
          : (isLiveRaw == 'false' || isLiveRaw == '0' ? false : true);
      final isRegRaw = (data['is_registered'] ?? data['isRegistered'] ?? '')
          .toString()
          .toLowerCase()
          .trim();
      final isRegistered = isRegRaw == 'true' || isRegRaw == '1';

      if (!isBackgroundIsolate && isLive) {
        unawaited(
          LocalNotificationService.instance
              .cancelSpeedCollaborationStartAlert(),
        );
      }

      if (!isBackgroundIsolate && isLive && eventId.isNotEmpty) {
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
          isLive: isLive,
          isRegistered: isRegistered,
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
                silent: instance._isAppInForeground || !isLive,
                isLive: isLive,
                isRegistered: isRegistered,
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
            silent:
                (!isBackgroundIsolate && instance._isAppInForeground) ||
                !isLive,
            isLive: isLive,
            isRegistered: isRegistered,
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
            silent:
                _isAppInForeground ||
                !isLive ||
                (isSameEvent && !transitionedToLive),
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
              silent:
                  _isAppInForeground ||
                  !isLive ||
                  (isSameEvent && !transitionedToLive),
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

  /// Removes the Android notification / iOS Live Activity (not the in-app banner).
  Future<void> _clearSystemSticky() async {
    _activeNotificationEventId = null;
    _activeNotificationTitle = null;
    _activeNotificationEndTimeMs = null;
    _activeNotificationIsLive = null;
    _activeNotificationIsRegistered = null;
    _iosFallbackNotifiedEventId = null;
    if (kIsWeb) return;

    try {
      await LocalNotificationService.instance
          .cancelSpeedCollaborationLiveNotification();
    } catch (_) {}

    if (Platform.isIOS) {
      try {
        await _iosLiveActivityChannel.invokeMethod('end');
      } catch (e) {
        debugPrint('[SpeedCollabLiveNotif] iOS Live Activity end note: $e');
      }
    }
  }

  /// Clears the system notification / Live Activity and the in-app banner.
  Future<void> clearLiveStickyNotification() async {
    _resyncTimer?.cancel();
    if (liveEventNotifier.value != null) {
      liveEventNotifier.value = null;
    }
    await _clearSystemSticky();
  }

  static const String _voicePlayedKey = 'speed_collab_voice_played_ids';

  /// Plays the "Speed networking has started!" voice alert once per live event
  /// while the app is in the foreground. "Once" is remembered on the device, so
  /// opening the app again never repeats it. A live event that started a while
  /// ago ([startedAt] older than 5 minutes) is not announced when the app opens.
  Future<void> _playLiveStartedVoiceOnce(
    String eventId, {
    DateTime? startedAt,
  }) async {
    final cleanId = eventId.trim();
    if (cleanId.isEmpty || kIsWeb || !_isAppInForeground) return;
    if (!_playedLiveStartSoundEventIds.add(cleanId)) return;

    try {
      final store = _cacheStore ?? HiveCacheStore();
      final saved = await store.get<dynamic>(
        AppCacheBoxes.appCacheBox,
        _voicePlayedKey,
      );
      final played = saved is List
          ? saved.map((e) => e.toString()).toList()
          : <String>[];
      if (played.contains(cleanId)) return;
      // Remember it first: even a skipped (old) start must not speak later.
      await store.set(
        AppCacheBoxes.appCacheBox,
        _voicePlayedKey,
        [...played, cleanId].takeLast(20),
      );

      final isOld =
          startedAt != null &&
          DateTime.now().difference(startedAt) > const Duration(minutes: 5);
      if (isOld) return;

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
    final nav =
        DeepLinkService.instance.navigatorKey.currentState ??
        (explicitContext != null ? Navigator.of(explicitContext) : null);
    if (nav == null) return;

    final live = currentLiveEvent;
    final targetId =
        (explicitEventId != null && explicitEventId.trim().isNotEmpty)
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
    _resyncTimer?.cancel();
    unawaited(_liveSoundPlayer.dispose());
    if (_isObserverRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _isObserverRegistered = false;
    }
  }
}

extension on List<String> {
  List<String> takeLast(int count) =>
      length <= count ? this : sublist(length - count);
}
