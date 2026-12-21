import '../../features/activity_planner/presentation/utils/planner_launch_target.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:unity_app/core/utils/secret_redactor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../cache/app_cache_keys.dart';
import '../cache/cache_store.dart';
import '../cache/hive_cache_store.dart';
import '../constants/api_endpoints.dart';
import '../network/dio_client.dart';
import 'deep_link_service.dart';
import 'local_notification_service.dart';
import '../../features/chat/presentation/bloc/chat_list/chat_list_bloc.dart';
import '../../features/chat/presentation/bloc/chat_list/chat_list_event.dart';
import '../../features/notifications/domain/entities/notification_entity.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/notifications/presentation/bloc/notifications_event.dart';
import '../../features/notifications/presentation/widgets/notification_router_helper.dart';
import '../../features/speed_networking/services/speed_collaboration_live_notification_service.dart';

import '../../firebase_options.dart';

/// Top-level background message handler required by Firebase Messaging
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
  debugPrint(
    '[PushNotificationService] Background message received: ${message.messageId}',
  );
  try {
    if (message.data['type'] == 'notification_recall') {
      final recallKey = (message.data['recall_key'] ?? '').toString().trim();
      if (recallKey.isNotEmpty) {
        await LocalNotificationService.cancelRecalledNotificationInBackground(
          recallKey,
        );
      }
      return;
    }

    if (message.data.isNotEmpty) {
      await SpeedCollaborationLiveNotificationService.handleRemoteLiveEventPayload(
        Map<String, dynamic>.from(message.data),
        isBackgroundIsolate: true,
      );
    }
  } catch (e) {
    debugPrint(
      '[PushNotificationService] Background live collab handler note: $e',
    );
  }
}

/// Central Push Notification Service managing FCM token lifecycle, permissions,
/// foreground presentation with local notifications, and background/terminated tap handling.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  DioClient? _dioClient;
  CacheStore? _cacheStore;

  bool _isInitialized = false;
  bool _isRegenerating = false;

  void initDependencies({
    required DioClient dioClient,
    required CacheStore cacheStore,
  }) {
    _dioClient = dioClient;
    _cacheStore = cacheStore;
  }

  /// Returns a stable device identifier
  Future<String> _getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? 'unknown_ios';
      }
    } catch (e) {
      debugPrint('[PushNotificationService] Error getting device ID: $e');
    }
    return '${_getPlatform()}_${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<String> _getAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      return packageInfo.version;
    } catch (e) {
      debugPrint('[PushNotificationService] Error getting app version: $e');
      return '1.8.10';
    }
  }

  String _getPlatform() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  String? _lastSyncedFcmToken;
  String? _lastSyncedAuthToken;
  DateTime? _lastSyncTime;

  /// Sends the FCM token to BOTH backend endpoints:
  /// 1. /user/push-token (includes app_version)
  /// 2. /push-tokens (central endpoint)
  Future<void> sendTokenToBackend(String fcmToken) async {
    if (_dioClient == null) {
      debugPrint('[PushNotificationService] DioClient not ready to send token');
      return;
    }

    try {
      final store = _cacheStore ?? HiveCacheStore();
      final authToken = await store.get<String>(
        AppCacheBoxes.authBox,
        AppCacheKeys.authToken,
      );

      if (authToken == null || authToken.trim().isEmpty) {
        debugPrint(
          '[PushNotificationService] User not logged in, skipping token backend registration',
        );
        return;
      }

      final now = DateTime.now();
      if (_lastSyncedFcmToken == fcmToken &&
          _lastSyncedAuthToken == authToken &&
          _lastSyncTime != null &&
          now.difference(_lastSyncTime!).inMilliseconds < 3000) {
        debugPrint(
          '[PushNotificationService] Skipping duplicate token sync (already synced in last 3s)',
        );
        return;
      }

      _lastSyncedFcmToken = fcmToken;
      _lastSyncedAuthToken = authToken;
      _lastSyncTime = now;

      final deviceId = await _getDeviceId();
      final platform = _getPlatform();
      final appVersion = await _getAppVersion();

      debugPrint(
        '[PushNotificationService] Syncing FCM token to backend: ${SecretRedactor.mask(fcmToken)}',
      );

      // 1. /notifications/push-token (Member app isolated endpoint)
      try {
        await _dioClient!.dio.post(
          ApiEndpoints.notificationsPushToken,
          data: {
            'token': fcmToken,
            'platform': platform,
            'device_id': deviceId,
            'app_version': appVersion,
            'app': 'member',
          },
        );
        debugPrint(
          '[PushNotificationService] ✅ Successfully updated: ${ApiEndpoints.notificationsPushToken}',
        );
      } catch (e) {
        debugPrint(
          '[PushNotificationService] ⚠️ Error updating ${ApiEndpoints.notificationsPushToken}: $e',
        );
      }

      // 2. /user/push-token
      try {
        await _dioClient!.dio.post(
          ApiEndpoints.pushTokenRegistration,
          data: {
            'token': fcmToken,
            'platform': platform,
            'device_id': deviceId,
            'app_version': appVersion,
            'app': 'member',
          },
        );
        debugPrint(
          '[PushNotificationService] ✅ Successfully updated: ${ApiEndpoints.pushTokenRegistration}',
        );
        if (!kIsWeb && Platform.isIOS) {
          unawaited(
            SpeedCollaborationLiveNotificationService.instance
                .syncPendingIosTokens(),
          );
        }
      } catch (e) {
        debugPrint(
          '[PushNotificationService] ⚠️ Error updating ${ApiEndpoints.pushTokenRegistration}: $e',
        );
      }

      // 3. /push-tokens
      try {
        await _dioClient!.dio.post(
          ApiEndpoints.pushTokens,
          data: {
            'token': fcmToken,
            'platform': platform,
            'device_id': deviceId,
            'app': 'member',
          },
        );
        debugPrint(
          '[PushNotificationService] ✅ Successfully updated: ${ApiEndpoints.pushTokens}',
        );
      } catch (e) {
        debugPrint(
          '[PushNotificationService] ⚠️ Error updating ${ApiEndpoints.pushTokens}: $e',
        );
      }
    } catch (e, st) {
      debugPrint(
        '[PushNotificationService] ❌ Failed to register push token: $e\n$st',
      );
    }
  }

  /// Ensures a fresh new token is generated and updated on restart / login
  Future<void> updateFcmTokenOnRestartOrLogin({
    bool forceNewToken = true,
  }) async {
    if (_isRegenerating) return;
    _isRegenerating = true;

    try {
      if (Platform.isIOS) {
        await _ensureAPNSTokenAvailable();
      }

      final store = _cacheStore ?? HiveCacheStore();
      final oldToken = await store.get<String>(
        AppCacheBoxes.authBox,
        'last_fcm_token',
      );

      if (forceNewToken) {
        try {
          debugPrint(
            '[PushNotificationService] 🔄 Deleting previous cached FCM token to force generation of a new token...',
          );
          await _messaging.deleteToken();
          // Give Firebase & Google Play Services a brief moment to clear cache
          await Future.delayed(const Duration(milliseconds: 300));
        } catch (e) {
          debugPrint(
            '[PushNotificationService] ⚠️ Note on deleting FCM token: $e',
          );
        }
      }

      String? fcmToken = await _messaging.getToken();
      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint(
          '[PushNotificationService] FCM token is null, waiting and retrying...',
        );
        await Future.delayed(const Duration(milliseconds: 800));
        fcmToken = await _messaging.getToken();
      }

      if (fcmToken != null && fcmToken.isNotEmpty) {
        await store.set(AppCacheBoxes.authBox, 'last_fcm_token', fcmToken);

        final isDifferent = oldToken != null && oldToken != fcmToken;

        if (kDebugMode) {
          debugPrint(
            '🔄 [FCM TOKEN REFRESH ON RESTART / LOGIN] '
            'old=${SecretRedactor.mask(oldToken)} '
            'new=${SecretRedactor.mask(fcmToken)} changed=$isDifferent',
          );
        }

        await sendTokenToBackend(fcmToken);
      }
    } catch (e) {
      debugPrint(
        '[PushNotificationService] Error updating FCM token on restart/login: $e',
      );
    } finally {
      _isRegenerating = false;
    }
  }

  /// Returns the current device FCM push token, checking cache first then FirebaseMessaging
  Future<String?> getDeviceToken() async {
    try {
      final store = _cacheStore ?? HiveCacheStore();
      final cached = await store.get<String>(
        AppCacheBoxes.authBox,
        'last_fcm_token',
      );
      if (cached != null && cached.trim().isNotEmpty) {
        return cached.trim();
      }
      return await _messaging.getToken();
    } catch (_) {
      return null;
    }
  }

  /// Ensures APNS token is ready on iOS
  Future<void> _ensureAPNSTokenAvailable() async {
    if (!Platform.isIOS) return;
    int attempts = 0;
    const maxAttempts = 5;

    while (attempts < maxAttempts) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          debugPrint('[PushNotificationService] APNS token ready: $apnsToken');
          return;
        }
      } catch (e) {
        debugPrint('[PushNotificationService] APNS token fetch error: $e');
      }
      attempts++;
      await Future.delayed(Duration(milliseconds: 400 * attempts));
    }
  }

  Map<String, dynamic>? _pendingNotificationPayload;
  bool _isAppReadyForNavigation = false;
  bool _hasHandledTerminatedInitialMessage = false;

  bool get hasPendingNotification =>
      _pendingNotificationPayload != null &&
      _pendingNotificationPayload!.isNotEmpty;

  /// Extracts comprehensive data map from RemoteMessage (combining data, notification title/body, messageId)
  Map<String, dynamic> extractPayloadFromRemoteMessage(RemoteMessage message) {
    final data = Map<String, dynamic>.from(message.data);
    if (message.notification != null) {
      if (message.notification!.title != null && !data.containsKey('title')) {
        data['title'] = message.notification!.title;
      }
      if (message.notification!.body != null && !data.containsKey('body')) {
        data['body'] = message.notification!.body;
      }
    }
    if (message.messageId != null && !data.containsKey('message_id')) {
      data['message_id'] = message.messageId;
    }
    return data;
  }

  /// Stashes or immediately routes the notification payload
  void setPendingNotificationPayload(Map<String, dynamic> data) {
    if (data.isEmpty) return;
    if (_isAppReadyForNavigation &&
        DeepLinkService.instance.navigatorKey.currentContext != null) {
      _pendingNotificationPayload = null;
      _hasHandledTerminatedInitialMessage = true;
      handleNotificationTap(data);
    } else {
      debugPrint(
        '[PushNotificationService] Stashing pending notification payload: $data',
      );
      _pendingNotificationPayload = Map<String, dynamic>.from(data);
    }
  }

  /// Called by SplashScreen / Navigation container when the base route (Home) is mounted
  void onAppReadyForNavigation() {
    _isAppReadyForNavigation = true;
    if (_pendingNotificationPayload != null &&
        _pendingNotificationPayload!.isNotEmpty) {
      final payload = Map<String, dynamic>.from(_pendingNotificationPayload!);
      _pendingNotificationPayload = null;
      _hasHandledTerminatedInitialMessage = true;
      debugPrint(
        '[PushNotificationService] Dispatching pending notification payload: $payload',
      );
      Future.delayed(const Duration(milliseconds: 350), () {
        handleNotificationTap(payload);
      });
    } else if (!_hasHandledTerminatedInitialMessage) {
      _hasHandledTerminatedInitialMessage = true;
      // Safety check: verify if there is an unhandled terminated FCM launch message (run at most once)
      _messaging
          .getInitialMessage()
          .then((msg) {
        if (msg != null) {
          final payload = extractPayloadFromRemoteMessage(msg);
          if (payload.isNotEmpty) {
                debugPrint(
                  '[PushNotificationService] Found getInitialMessage onAppReady: $payload',
                );
            Future.delayed(const Duration(milliseconds: 350), () {
              handleNotificationTap(payload);
            });
          }
        }
          })
          .catchError((e) {
            debugPrint(
              '[PushNotificationService] getInitialMessage check error: $e',
            );
      });
    }
  }

  String? _activeChatPeerId;
  String? _activeChatId;
  String? _activeCircleId;
  bool _isChatScreenActive = false;

  /// Registers active direct chat screen
  void setActiveDirectChat({String? chatId, String? peerUserId}) {
    _activeChatId = chatId;
    _activeChatPeerId = peerUserId;
    _isChatScreenActive = true;
    debugPrint(
      '[PushNotificationService] Active Direct Chat set: peer=$peerUserId, chat=$chatId',
    );
  }

  /// Clears active direct chat screen
  void clearActiveDirectChat() {
    _activeChatId = null;
    _activeChatPeerId = null;
    _isChatScreenActive = false;
    debugPrint('[PushNotificationService] Active Direct Chat cleared');
  }

  /// Registers active circle chat screen
  void setActiveCircleChat(String? circleId) {
    _activeCircleId = circleId;
    _isChatScreenActive = true;
    debugPrint(
      '[PushNotificationService] Active Circle Chat set: circle=$circleId',
    );
  }

  /// Clears active circle chat screen
  void clearActiveCircleChat() {
    _activeCircleId = null;
    _isChatScreenActive = false;
    debugPrint('[PushNotificationService] Active Circle Chat cleared');
  }

  /// Normalizes nested data/payload structures from Firebase FCM payloads
  Map<String, dynamic> _normalizePayloadData(Map<String, dynamic> data) {
    final result = Map<String, dynamic>.from(data);

    // Unpack nested 'data' map or string
    if (data['data'] != null) {
      if (data['data'] is Map) {
        final innerData = Map<String, dynamic>.from(data['data'] as Map);
        innerData.forEach((key, value) {
          result.putIfAbsent(key, () => value);
        });
      } else if (data['data'] is String &&
          data['data'].toString().trim().startsWith('{')) {
        try {
          final decoded = jsonDecode(data['data'] as String);
          if (decoded is Map) {
            decoded.forEach((key, value) {
              result.putIfAbsent(key.toString(), () => value);
            });
          }
        } catch (_) {}
      }
    }

    // Unpack nested 'payload' map or string
    if (data['payload'] != null) {
      if (data['payload'] is Map) {
        final innerPayload = Map<String, dynamic>.from(data['payload'] as Map);
        innerPayload.forEach((key, value) {
          result.putIfAbsent(key, () => value);
        });
      } else if (data['payload'] is String &&
          data['payload'].toString().trim().startsWith('{')) {
        try {
          final decoded = jsonDecode(data['payload'] as String);
          if (decoded is Map) {
            decoded.forEach((key, value) {
              result.putIfAbsent(key.toString(), () => value);
            });
          }
        } catch (_) {}
      }
    }

    return result;
  }

  /// Evaluates whether an incoming message notification should be suppressed (e.g. user is actively inside the chat)
  bool shouldSuppressNotification(Map<String, dynamic> rawData) {
    final data = _normalizePayloadData(rawData);
    final type =
        (data['type'] ??
                data['notification_type'] ??
                data['activity_type'] ??
                '')
        .toString()
        .toLowerCase()
        .trim();
    final category = (data['category'] ?? '').toString().toLowerCase().trim();
    final screen =
        (data['screen'] ??
                data['navigation_screen'] ??
                data['tap_destination'] ??
                '')
        .toString()
        .toLowerCase()
        .trim();
    final title = (data['title'] ?? '').toString().toLowerCase().trim();
    final body = (data['body'] ?? data['message'] ?? '')
        .toString()
        .toLowerCase()
        .trim();

    final isChatMsg =
        type.contains('chat') ||
        type.contains('message') ||
        type == 'direct_message' ||
        type == 'direct_chat' ||
        type == 'circle_chat' ||
        category.contains('chat') ||
        category.contains('message') ||
        screen.contains('chat') ||
        title.contains('new message') ||
        title.contains('chat') ||
        body.contains('sent you a message');

    if (!isChatMsg) return false;

    if (_isChatScreenActive) {
      final incomingPeerId =
          (data['peer_id'] ??
                  data['sender_id'] ??
                  data['from_user_id'] ??
                  data['user_id'] ??
                  '')
              .toString()
              .trim();
      final incomingChatId = (data['chat_id'] ?? data['conversation_id'] ?? '')
          .toString()
          .trim();
      final incomingCircleId = (data['circle_id'] ?? '').toString().trim();

      if (_activeChatPeerId != null &&
          incomingPeerId.isNotEmpty &&
          _activeChatPeerId == incomingPeerId) {
        return true;
      }
      if (_activeChatId != null &&
          incomingChatId.isNotEmpty &&
          _activeChatId == incomingChatId) {
        return true;
      }
      if (_activeCircleId != null &&
          incomingCircleId.isNotEmpty &&
          _activeCircleId == incomingCircleId) {
        return true;
      }

      // Do not suppress notifications from other peers or other circles
      return false;
    }

    return false;
  }

  /// Initializes FCM listeners, permissions, foreground notifications, and tap routing
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      // 1. Initialize Local Notification Service
      await LocalNotificationService.instance.init();

      // 2. Request notification permissions
      final NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint(
        '[PushNotificationService] Permission status: ${settings.authorizationStatus}',
      );

      // 2. Set foreground presentation options (iOS)
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 3. Background messaging handler registration
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // 4. Foreground message listener -> Show local notification (suppressed if chat active)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint(
          '[PushNotificationService] Foreground message received: ${message.messageId}',
        );
        final data = extractPayloadFromRemoteMessage(message);

        // Handle silent notification recall (e.g. post unliked)
        if (data['type'] == 'notification_recall') {
          final recallKey = (data['recall_key'] ?? '').toString().trim();
          if (recallKey.isNotEmpty) {
            await LocalNotificationService.instance.cancelRecalledNotification(
              recallKey,
            );
          }
          refreshInAppNotifications();
          return;
        }

        // Handle Speed Networking sticky live start / end triggers first
        final handledLive =
            await SpeedCollaborationLiveNotificationService.handleRemoteLiveEventPayload(
              data,
              suppressInAppSound:
                  !kIsWeb && Platform.isIOS && message.notification != null,
            );
        if (handledLive) return;

        // A push means something changed on the server: bring the bell and the
        // chat badge in the home app bar up to date without waiting for a
        // screen change.
        refreshInAppNotifications();
        if (_isChatPayload(data)) refreshChatUnread();

        if (shouldSuppressNotification(data)) {
          debugPrint(
            '[PushNotificationService] Suppressing foreground chat notification because chat is active.',
          );
          return;
        }

        final title = data['title']?.toString();
        final body = data['body']?.toString() ?? data['message']?.toString();

        if (title != null || body != null) {
          LocalNotificationService.instance.showNotification(
            id: message.hashCode,
            title: title ?? 'Peers Global',
            body: body ?? '',
            payload: data,
          );
        }
      });

      // 5. On Token Refresh listener
      _messaging.onTokenRefresh.listen((newToken) {
        debugPrint(
          '[PushNotificationService] FCM token refreshed: ${SecretRedactor.mask(newToken)}',
        );
        final store = _cacheStore ?? HiveCacheStore();
        store.set(AppCacheBoxes.authBox, 'last_fcm_token', newToken);
        sendTokenToBackend(newToken);
      });

      // 6. Interactive Tap handling when app is opened from Background
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        final payload = extractPayloadFromRemoteMessage(message);
        debugPrint(
          '[PushNotificationService] Notification tapped in background: $payload',
        );
        handleNotificationTap(payload);
      });

      // 7. Interactive Tap handling when app is opened from Terminated state
      try {
        final initialMessage = await _messaging.getInitialMessage();
        if (initialMessage != null) {
          final payload = extractPayloadFromRemoteMessage(initialMessage);
          if (payload.isNotEmpty) {
            debugPrint(
              '[PushNotificationService] Terminated app launch via FCM: $payload',
            );
            setPendingNotificationPayload(payload);
          }
        }
      } catch (e) {
        debugPrint(
          '[PushNotificationService] Error checking initial message: $e',
        );
      }

      // 8. Trigger initial token sync
      updateFcmTokenOnRestartOrLogin();

      _isInitialized = true;
      debugPrint('[PushNotificationService] Initialized successfully');
    } catch (e, st) {
      debugPrint('[PushNotificationService] Initialization error: $e\n$st');
    }
  }

  /// Triggers a silent refresh of the in-app Notifications list & unread badge.
  void refreshInAppNotifications() {
    final context = DeepLinkService.instance.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    try {
      context.read<NotificationsBloc>().add(
        const NotificationsRefreshRequested(),
      );
    } catch (_) {}
  }

  Timer? _chatUnreadTimer;

  /// Refreshes the unread chat count shown on the chat icon in the app bars.
  /// Waits a moment so the server has counted the new message, and merges a
  /// burst of messages into one request.
  void refreshChatUnread() {
    _chatUnreadTimer?.cancel();
    _chatUnreadTimer = Timer(const Duration(milliseconds: 700), () {
      final context = DeepLinkService.instance.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      try {
        context.read<ChatListBloc>().add(const RefreshChatListEvent());
      } catch (_) {}
    });
  }

  bool _isChatPayload(Map<String, dynamic> rawData) {
    final data = _normalizePayloadData(rawData);
    final type =
        (data['type'] ??
                data['notification_type'] ??
                data['activity_type'] ??
                '')
            .toString()
            .toLowerCase();
    final screen =
        (data['screen'] ??
                data['navigation_screen'] ??
                data['tap_destination'] ??
                '')
            .toString()
            .toLowerCase();
    return type.contains('chat') ||
        type.contains('message') ||
        screen.contains('chat') ||
        data['chat_id'] != null ||
        data['conversation_id'] != null;
  }

  String? _lastHandledMessageKey;
  DateTime? _lastHandledMessageTime;

  /// Helper to route notifications using NotificationRouterHelper
  void handleNotificationTap(
    Map<String, dynamic> rawData, {
    int retryCount = 0,
  }) {
    if (rawData.isEmpty) return;
    final data = _normalizePayloadData(rawData);

    // Prevent duplicate triggers for the same notification payload within 2 seconds
    final messageKey =
        data['message_id']?.toString() ??
        data['notification_id']?.toString() ??
        data['id']?.toString() ??
        (data['order_id'] != null
            ? 'order_${data['order_id']}'
            : (data['product_id'] != null
                ? 'product_${data['product_id']}'
                : (data['event_id'] != null
                    ? 'event_${data['event_id']}'
                    : (data['circle_id'] != null
                        ? 'circle_${data['circle_id']}'
                        : (data['chat_id'] != null
                            ? 'chat_${data['chat_id']}'
                            : (data['peer_id'] != null
                                ? 'peer_${data['peer_id']}'
                                : (data['post_id'] != null
                                    ? 'post_${data['post_id']}'
                                    : (data['ask_id'] != null
                                        ? 'ask_${data['ask_id']}'
                                        : '${data['type'] ?? data['screen'] ?? 'notif'}_${data['created_at'] ?? DateTime.now().millisecondsSinceEpoch}'))))))));
    final now = DateTime.now();
    if (_lastHandledMessageKey == messageKey &&
        _lastHandledMessageTime != null &&
        now.difference(_lastHandledMessageTime!).inMilliseconds < 2000) {
      debugPrint(
        '[PushNotificationService] Ignoring duplicate notification tap for key: $messageKey',
      );
      return;
    }
    final context = DeepLinkService.instance.navigatorKey.currentContext;
    if (context == null) {
      if (retryCount < 15) {
        debugPrint(
          '[PushNotificationService] Context not ready yet (attempt $retryCount), retrying...',
        );
        Future.delayed(const Duration(milliseconds: 300), () {
          handleNotificationTap(data, retryCount: retryCount + 1);
        });
      } else {
        debugPrint(
          '[PushNotificationService] Storing as pending notification after retries.',
        );
        _pendingNotificationPayload = Map<String, dynamic>.from(data);
      }
      return;
    }

    try {
      // Don't mark a cold-start tap as handled until navigation is ready.
      _lastHandledMessageKey = messageKey;
      _lastHandledMessageTime = now;
      _pendingNotificationPayload = null;
      if (PlannerLaunchTarget.open(context, data)) return;
      debugPrint('[PushNotificationService] Routing notification tap: $data');
      final destination =
          data['tap_destination']?.toString() ??
          data['screen']?.toString() ??
          data['navigation_screen']?.toString() ??
          data['route']?.toString() ??
          data['path']?.toString() ??
          data['destination']?.toString();

      final category = data['category']?.toString() ?? '';
      final type =
          data['type']?.toString() ??
          data['notification_type']?.toString() ??
          data['activity_type']?.toString() ??
          '';

      final notification = NotificationEntity(
        id: data['id']?.toString() ?? data['notification_id']?.toString() ?? '',
        type: type,
        category: category,
        title: data['title']?.toString() ?? '',
        body: data['body']?.toString() ?? data['message']?.toString() ?? '',
        message: data['message']?.toString() ?? '',
        screen: destination,
        tapDestination: destination,
        referenceId:
            data['order_id']?.toString() ??
            data['orderId']?.toString() ??
            data['product_id']?.toString() ??
            data['productId']?.toString() ??
            data['event_id']?.toString() ??
            data['eventId']?.toString() ??
            data['circle_id']?.toString() ??
            data['circleId']?.toString() ??
            data['reference_id']?.toString() ??
            data['referenceId']?.toString() ??
            data['ref_id']?.toString() ??
            data['post_id']?.toString() ??
            data['ask_id']?.toString() ??
            data['circular_id']?.toString() ??
            data['user_id']?.toString() ??
            data['sender_id']?.toString() ??
            data['peer_id']?.toString() ??
            data['chat_id']?.toString(),
        referenceType:
            data['reference_type']?.toString() ??
            data['referenceType']?.toString(),
        metaData: data,
      );

      NotificationRouterHelper.handleNotificationTap(context, notification);
    } catch (e, st) {
      debugPrint(
        '[PushNotificationService] Error navigating on notification tap: $e\n$st',
      );
    }
  }
}
