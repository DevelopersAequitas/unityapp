import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'push_notification_service.dart';

/// Deterministic 32-bit FNV-1a hash for mapping a backend recall_key/dedupe_key
/// to a stable local notification ID across isolates and app restarts.
int notificationIdFromKey(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// Top-level background notification tap handler for local notifications
@pragma('vm:entry-point')
void notificationTapBackgroundHandler(NotificationResponse response) {
  final payloadString = response.payload;
  if (payloadString == null || payloadString.isEmpty) return;
  try {
    final Map<String, dynamic> payload = jsonDecode(payloadString);
    PushNotificationService.instance.setPendingNotificationPayload(payload);
  } catch (e) {
    debugPrint('[LocalNotificationService] Background tap handler error: $e');
  }
}

/// Service responsible for displaying native system heads-up notifications
/// when the app is in the foreground / running, and routing on tap.
class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'peers_unity_notifications_woodblock';
  static const String _channelName = 'Peers Global Notifications';
  static const String _channelDescription =
      'Real-time updates, messages, connections, and meeting alerts';
  static const String _soundName = 'peers_woodblock';
  static const String _speedCollabLiveSoundName = 'speed_networking_started';

  static const String _speedCollabLiveChannelId =
      'peers_speed_collab_live_channel_v2';
  static const String _speedCollabLiveChannelName = 'Speed Networking Live';
  static const String _speedCollabLiveChannelDescription =
      'Persistent live notification while a Speed Networking event is active';
  static const int speedCollabLiveNotificationId = 904201;
  static const int shortsUploadNotificationId = 904202;
  static const int shortsUploadCompleteNotificationId = 904203;
  static const String _shortsUploadChannelId = 'peers_shorts_uploads';
  static const MethodChannel _shortsUploadNativeChannel = MethodChannel(
    'com.peers.peersunity/shorts_upload_android',
  );
  static const MethodChannel _androidStickyChannel = MethodChannel(
    'com.peers.peersunity/speed_collab_sticky_android',
  );

  bool _isInitialized = false;

  Future<bool> requestShortsUploadNotificationPermission() async {
    await init(requestPermissions: true);
    if (kIsWeb || !Platform.isAndroid) return false;
    final android = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _shortsUploadChannelId,
        'Short uploads',
        description: 'Progress and completion for Shorts uploads',
        importance: Importance.low,
        playSound: false,
      ),
    );
    return granted ?? false;
  }

  Future<void> startShortsUploadForegroundService() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _shortsUploadNativeChannel.invokeMethod<bool>('start');
  }

  Future<void> showShortsUploadProgress(int percentage) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _shortsUploadNativeChannel.invokeMethod<bool>('progress', {
      'percentage': percentage.clamp(0, 100).toInt(),
    });
  }

  Future<void> finishShortsUpload({required bool completedInBackground}) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await showShortsUploadProgress(100);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await _shortsUploadNativeChannel.invokeMethod<bool>('stop');
    await _localNotifications.cancel(id: shortsUploadNotificationId);
    if (!completedInBackground) return;
    await _localNotifications.show(
      id: shortsUploadCompleteNotificationId,
      title: 'Your Short is live',
      body: 'Your video was added to Shorts.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _shortsUploadChannelId,
          'Short uploads',
          channelDescription: 'Progress and completion for Shorts uploads',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          autoCancel: true,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  Future<void> clearShortsUploadNotification() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _shortsUploadNativeChannel.invokeMethod<bool>('stop');
      } catch (_) {}
      await _localNotifications.cancel(id: shortsUploadNotificationId);
    }
  }

  Future<void> init({bool requestPermissions = true}) async {
    if (_isInitialized) return;

    // 1. Android Initialization Settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // 2. iOS / macOS Initialization Settings
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: requestPermissions,
      requestBadgePermission: requestPermissions,
      requestSoundPermission: requestPermissions,
    );

    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    // 3. Initialize plugin with response callbacks (foreground + background)
    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse:
          notificationTapBackgroundHandler,
    );

    // 4. Create High-Importance Android Notification Channel with custom sound
    final androidNotificationPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidNotificationPlugin != null) {
      const customSound = RawResourceAndroidNotificationSound(_soundName);

      await androidNotificationPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
          playSound: true,
          sound: customSound,
          enableVibration: true,
        ),
      );

      await androidNotificationPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'high_importance_channel',
          'High Importance Notifications',
          description: 'Used for important alerts and messages',
          importance: Importance.max,
          playSound: true,
          sound: customSound,
          enableVibration: true,
        ),
      );

      await androidNotificationPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _speedCollabLiveChannelId,
          _speedCollabLiveChannelName,
          description: _speedCollabLiveChannelDescription,
          importance: Importance.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(_speedCollabLiveSoundName),
          enableVibration: true,
          showBadge: true,
        ),
      );

      // Request notification permission for Android 13+ (API 33+) only when an Activity is attached
      if (requestPermissions) {
        try {
          await androidNotificationPlugin.requestNotificationsPermission();
        } catch (e) {
          debugPrint('[LocalNotificationService] Permission request note: $e');
        }
      }
    }

    // 5. Check if app was launched by tapping a local notification from terminated state
    try {
      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (launchDetails != null &&
          launchDetails.didNotificationLaunchApp &&
          launchDetails.notificationResponse != null) {
        final payloadString = launchDetails.notificationResponse!.payload;
        if (payloadString != null && payloadString.isNotEmpty) {
          final Map<String, dynamic> payload = jsonDecode(payloadString);
          debugPrint(
            '[LocalNotificationService] Terminated app launch via local notification: $payload',
          );
          PushNotificationService.instance.setPendingNotificationPayload(
            payload,
          );
        }
      }
    } catch (e) {
      debugPrint(
        '[LocalNotificationService] Error checking app launch details: $e',
      );
    }

    _isInitialized = true;
    debugPrint('[LocalNotificationService] Initialized successfully');
  }

  /// Displays a native system notification pop-up
  Future<void> showNotification({
    int? id,
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {
    final recallKey = (payload?['recall_key'] ?? payload?['dedupe_key'] ?? '')
        .toString()
        .trim();
    final notifId = recallKey.isNotEmpty
        ? notificationIdFromKey(recallKey)
        : (id ?? DateTime.now().millisecondsSinceEpoch.remainder(100000));

    const customSound = RawResourceAndroidNotificationSound(_soundName);

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: customSound,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      tag: recallKey.isNotEmpty ? recallKey : null,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: '$_soundName.wav',
      threadIdentifier: recallKey.isNotEmpty ? recallKey : null,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    final payloadString = payload != null ? jsonEncode(payload) : null;

    await _localNotifications.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: notificationDetails,
      payload: payloadString,
    );
  }

  /// Cancels a recalled OS-tray notification matching [recallKey].
  Future<void> cancelRecalledNotification(String recallKey) async {
    final key = recallKey.trim();
    if (key.isEmpty) return;
    await init(requestPermissions: false);
    try {
      await _localNotifications.cancel(
        id: notificationIdFromKey(key),
        tag: key,
      );
      await _localNotifications.cancel(id: 0, tag: key);
    } catch (e) {
      debugPrint(
        '[LocalNotificationService] Error cancelling recall ($key): $e',
      );
    }
  }

  /// Background-isolate-safe helper to cancel a recalled OS-tray notification.
  static Future<void> cancelRecalledNotificationInBackground(
    String recallKey,
  ) async {
    final key = recallKey.trim();
    if (key.isEmpty) return;
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await plugin.cancel(id: notificationIdFromKey(key), tag: key);
      await plugin.cancel(id: 0, tag: key);
    } catch (e) {
      debugPrint(
        '[LocalNotificationService] Background recall cancel error ($key): $e',
      );
    }
  }

  /// Displays notification directly from a remote FCM payload map
  Future<void> showFromRemotePayload(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) async {
    if (PushNotificationService.instance.shouldSuppressNotification(data)) {
      debugPrint(
        '[LocalNotificationService] Suppressing notification because chat is active',
      );
      return;
    }

    final displayTitle =
        title ??
        data['title']?.toString() ??
        data['notification_title']?.toString() ??
        'Peers Global';
    final displayBody =
        body ??
        data['body']?.toString() ??
        data['message']?.toString() ??
        data['notification_body']?.toString() ??
        '';

    await showNotification(
      title: displayTitle,
      body: displayBody,
      payload: data,
    );
  }

  /// Displays a persistent ongoing sticky notification on Android (un-dismissible
  /// even on Android 14+ via native FLAG_NO_CLEAR + deleteIntent re-pin receiver),
  /// or a Time-Sensitive notification fallback on iOS when Live Activity is
  /// unavailable.
  Future<void> showSpeedCollaborationLiveStickyNotification({
    required String eventId,
    required String title,
    DateTime? endTime,
    bool isBackgroundIsolate = false,
    bool silent = false,
    bool isLive = true,
    bool isRegistered = false,
  }) async {
    await init(requestPermissions: !isBackgroundIsolate);

    final now = DateTime.now();
    final hasValidEnd = endTime != null && endTime.isAfter(now);
    final timeoutAfterMs = (isLive && hasValidEnd)
        ? endTime.difference(now).inMilliseconds.clamp(5000, 28800000)
        : null;
    final cleanTitle = title.trim().isNotEmpty
        ? title.trim()
        : 'Speed Networking';

    // Prefer native Android sticky helper (Foreground Service + DecoratedCustomViewStyle
    // + deleteIntent BroadcastReceiver). When triggered from the FCM background isolate on
    // Android, native SpeedCollabFcmReceiver already handles displaying the custom
    // notification immediately so we must not overwrite it with a plain notification.
    if (!kIsWeb && Platform.isAndroid) {
      if (isBackgroundIsolate) {
        return;
      }
      try {
        final shown = await _androidStickyChannel.invokeMethod<bool>('show', {
          'event_id': eventId,
          'title': cleanTitle,
          'end_time_ms': hasValidEnd ? endTime.millisecondsSinceEpoch : 0,
          'silent': silent,
          'is_live': isLive,
          'is_registered': isRegistered,
        });
        if (shown == true) return;
      } catch (e) {
        debugPrint(
          '[LocalNotificationService] Native Android sticky fallback note: $e',
        );
      }
    }

    final bodyText = isLive
        ? 'Speed Networking is live! Join 1-on-1 collaboration now.'
        : (isRegistered
              ? 'You are registered ✓ · Starts soon.'
              : 'Speed Networking starts today! Tap to register.');
    final statusBadge = isLive ? 'LIVE NOW' : 'TODAY';
    final actionLabel = isLive
        ? 'Join Now'
        : (isRegistered ? 'Registered ✓' : 'Register');

    final androidDetails = AndroidNotificationDetails(
      _speedCollabLiveChannelId,
      _speedCollabLiveChannelName,
      channelDescription: _speedCollabLiveChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      silent: silent,
      sound: const RawResourceAndroidNotificationSound(
        _speedCollabLiveSoundName,
      ),
      // FLAG_ONGOING_EVENT (2) | FLAG_NO_CLEAR (32)
      additionalFlags: Int32List.fromList(<int>[2, 32]),
      color: const Color(0xFF1D4ED8),
      subText: statusBadge,
      category: AndroidNotificationCategory.event,
      visibility: NotificationVisibility.public,
      showWhen: hasValidEnd,
      when: hasValidEnd ? endTime.millisecondsSinceEpoch : null,
      usesChronometer: hasValidEnd,
      chronometerCountDown: hasValidEnd,
      timeoutAfter: timeoutAfterMs,
      styleInformation: BigTextStyleInformation(
        bodyText,
        contentTitle: '$statusBadge · $cleanTitle',
        summaryText: 'Peers Global · Speed Networking',
      ),
      icon: '@mipmap/ic_launcher',
      actions: <AndroidNotificationAction>[
        if (isLive || !isRegistered)
          AndroidNotificationAction(
            'join_speed_collab_live',
            actionLabel,
            showsUserInterface: true,
            cancelNotification: false,
          ),
      ],
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: false,
      presentSound: !silent && isLive,
      sound: '$_speedCollabLiveSoundName.wav',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    final payload = <String, dynamic>{
      'type': 'speed_collaboration_live',
      'screen': 'speed_networking_event_details',
      'event_id': eventId,
      'title': cleanTitle,
    };

    await _localNotifications.show(
      id: speedCollabLiveNotificationId,
      title: '$statusBadge · $cleanTitle',
      body: bodyText,
      notificationDetails: notificationDetails,
      payload: jsonEncode(payload),
    );
  }

  static const int _speedCollabStartAlertId = speedCollabLiveNotificationId + 2;

  /// Makes the phone itself announce "Speed Networking is live" at [startAt],
  /// even when the app was swiped away and no push reaches it.
  /// - Android: an alarm that shows the pinned LIVE NOW notification with sound.
  /// - iOS: a scheduled alert with the start sound (iOS cannot pin anything
  ///   from a local alert; only a Live Activity push can).
  Future<void> scheduleSpeedCollaborationStartAlert({
    required String eventId,
    required String title,
    required DateTime startAt,
    DateTime? endAt,
  }) async {
    if (kIsWeb || !startAt.isAfter(DateTime.now())) return;
    final cleanTitle = title.trim().isNotEmpty
        ? title.trim()
        : 'Speed Networking';
    try {
      if (Platform.isAndroid) {
        await _androidStickyChannel.invokeMethod<bool>('scheduleStart', {
          'event_id': eventId,
          'title': cleanTitle,
          'start_time_ms': startAt.millisecondsSinceEpoch,
          'end_time_ms': endAt?.millisecondsSinceEpoch ?? 0,
        });
      } else if (Platform.isIOS) {
        await init(requestPermissions: false);
        const darwin = DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          sound: '$_speedCollabLiveSoundName.wav',
          interruptionLevel: InterruptionLevel.timeSensitive,
        );
        await _localNotifications.zonedSchedule(
          id: _speedCollabStartAlertId,
          title: 'LIVE NOW · $cleanTitle',
          body: 'Speed Networking is live! Join 1-on-1 collaboration now.',
          scheduledDate: tz.TZDateTime.from(startAt, tz.UTC),
          notificationDetails: const NotificationDetails(iOS: darwin),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: jsonEncode(<String, dynamic>{
            'type': 'speed_collaboration_live',
            'screen': 'speed_networking_event_details',
            'event_id': eventId,
            'title': cleanTitle,
          }),
        );
      }
    } catch (e) {
      debugPrint('[LocalNotificationService] Start alert schedule note: $e');
    }
  }

  /// Removes the alert made by [scheduleSpeedCollaborationStartAlert].
  Future<void> cancelSpeedCollaborationStartAlert() async {
    if (kIsWeb) return;
    try {
      if (Platform.isAndroid) {
        await _androidStickyChannel.invokeMethod<bool>('cancelStart');
      } else if (Platform.isIOS) {
        await _localNotifications.cancel(id: _speedCollabStartAlertId);
      }
    } catch (_) {}
  }

  /// Dismisses the persistent Speed Networking live notification.
  Future<void> cancelSpeedCollaborationLiveNotification() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _androidStickyChannel.invokeMethod('cancel');
      } catch (_) {}
    }
    try {
      await _localNotifications.cancel(id: speedCollabLiveNotificationId);
    } catch (e) {
      debugPrint(
        '[LocalNotificationService] Error cancelling live sticky notification: $e',
      );
    }
  }

  static const String _reminderChannelId = 'peers_planner_reminders';

  /// Alerts waiting to fire, so a caller can find and remove its own.
  Future<List<PendingNotificationRequest>> pendingNotifications() async {
    await init(requestPermissions: false);
    return _localNotifications.pendingNotificationRequests();
  }

  Future<void> cancelById(int id) async {
    await init(requestPermissions: false);
    await _localNotifications.cancel(id: id);
  }

  /// Shows a notification at [at] (device time), even if the app is closed.
  /// It is exact when the phone allows exact alarms and within a few minutes
  /// otherwise. Asks for notification permission the first time.
  Future<void> scheduleAt({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required Map<String, dynamic> payload,
  }) async {
    await init(requestPermissions: true);
    final android = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    var exact = false;
    if (android != null) {
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          _reminderChannelId,
          'Peers Activity reminders',
          description: 'Alerts for tasks, notes and milestones you set',
          importance: Importance.high,
        ),
      );
      exact = await android.canScheduleExactNotifications() ?? false;
    }
    const darwin = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    );
    await _localNotifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannelId,
          'Peers Activity reminders',
          channelDescription: 'Alerts for tasks, notes and milestones you set',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: darwin,
        macOS: darwin,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: jsonEncode(payload),
    );
  }

  /// Callback when user taps on the native system notification banner
  void _onNotificationTapped(NotificationResponse response) {
    final payloadString = response.payload;
    if (payloadString == null || payloadString.isEmpty) return;

    try {
      final Map<String, dynamic> payload = jsonDecode(payloadString);
      PushNotificationService.instance.handleNotificationTap(payload);
    } catch (e) {
      debugPrint(
        '[LocalNotificationService] Error handling tapped notification: $e',
      );
    }
  }
}
