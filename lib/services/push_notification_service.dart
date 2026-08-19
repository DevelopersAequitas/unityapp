import 'dart:io';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/notification_navigation_service.dart';
import 'package:unity/services/event_bus_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// PushNotificationService
///
/// Centralized, reusable service that:
/// - Requests notification permission (Android 13+ and iOS).
/// - Obtains and logs the current FCM device token.
/// - Sends the FCM token to the backend (POST /push-tokens) when logged in.
/// - Listens for token refresh and re-sends the token.
/// - Listens for foreground messages and logs their contents.
///
/// This service is intentionally UI‑agnostic (no navigation or dialogs)
/// so it can be safely initialized from `main.dart` during app startup.
class PushNotificationService {
  PushNotificationService._internal();

  static const String _deviceIdKey = 'fcm_device_id';

  /// Singleton instance – use `PushNotificationService.instance`.
  static final PushNotificationService instance =
      PushNotificationService._internal();

  final  FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();
  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  
  /// Flag to prevent recursive loops during forced token regeneration.
  bool _isRegenerating = false;

  /// Returns a stable device identifier for this app install.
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
      debugPrint('[FCM] Error getting device ID: $e');
    }
    
    // Fallback to legacy method if device_info_plus fails
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null || deviceId.isEmpty) {
      final platform = _getPlatform();
      deviceId = '${platform}_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(_deviceIdKey, deviceId);
    }
    return deviceId;
  }

  Future<String> _getAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      return packageInfo.version;
    } catch (e) {
      debugPrint('[FCM] Error getting app version: $e');
      return '1.0.0';
    }
  }

  String _getPlatform() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  /// Sends the FCM token to BOTH backend endpoints as requested.
  /// 1. /user/push-token (includes app_version)
  /// 2. /push-tokens (central endpoint)
  Future<void> _sendTokenToBackend(String fcmToken) async {
    try {
      final deviceId = await _getDeviceId();
      final platform = _getPlatform();
      final appVersion = await _getAppVersion();

      debugPrint('[FCM] Sending token to backend endpoints...');

      // API 1: Registration for the version table
      final response1 = await _apiService.post(
        ApiEndpoints.pushTokenRegistration,
        body: {
          'token': fcmToken,
          'platform': platform,
          'device_id': deviceId,
          'app_version': appVersion,
        },
        requiresAuth: true,
      );

      // API 2: Central push token registration
      final response2 = await _apiService.post(
        ApiEndpoints.pushTokens,
        body: {
          'token': fcmToken,
          'platform': platform,
          'device_id': deviceId,
        },
        requiresAuth: true,
      );

      if ((response1.statusCode == 200 || response1.statusCode == 201) &&
          (response2.statusCode == 200 || response2.statusCode == 201)) {
        debugPrint('✅ [FCM] SUCCESS: Token registered on BOTH backend endpoints.');
      } else {
        debugPrint(
          '⚠️ [FCM] PARTIAL SUCCESS/ERROR: '
          'API 1 (/user/push-token): ${response1.statusCode}, '
          'API 2 (/push-tokens): ${response2.statusCode}'
        );
        debugPrint('Response 1: ${response1.body}');
        debugPrint('Response 2: ${response2.body}');
      }
    } catch (e, st) {
      debugPrint('❌ [FCM] CRITICAL: Failed to send push token to backend: $e');
      debugPrint('[FCM] $st');
    }
  }

  /// Sends a FRESH FCM token to the backend if the user is logged in.
  /// Force generates a new token on every call as requested.
  /// On iOS, ensures APNS token is available first.
  Future<void> sendTokenToBackendIfLoggedIn() async {
    final authToken = await _authStorage.getToken();
    if (authToken == null || authToken.isEmpty) {
      debugPrint('[FCM] Not logged in - skipping token regeneration');
      return;
    }
    if (_isRegenerating) {
      debugPrint('[FCM] Already regenerating - skipping duplicate request');
      return;
    }
    
    _isRegenerating = true;
    try {
      debugPrint('[FCM] Starting forced token regeneration...');
      
      // On iOS, ensure APNS token is available BEFORE attempting FCM token
      if (Platform.isIOS) {
        await _ensureAPNSTokenAvailable();
      }
      
      // 1. Force generate a new token by deleting the current one
      try {
        await _messaging.deleteToken();
        debugPrint('[FCM] Current token deleted to force regeneration.');
        // Longer delay for iOS to ensure internal cleanup
        await Future.delayed(Duration(milliseconds: Platform.isIOS ? 1000 : 500));
      } catch (e) {
        debugPrint('[FCM] Note: deleteToken failed: $e');
      }

      // 2. Obtain the new token with retry logic for iOS
      String? fcmToken;
      int tokenAttempts = 0;
      const maxTokenAttempts = 3;
      
      while (tokenAttempts < maxTokenAttempts && (fcmToken == null || fcmToken.isEmpty)) {
        try {
          fcmToken = await _messaging.getToken();
          if (fcmToken != null && fcmToken.isNotEmpty) {
            debugPrint('[FCM] ✅ New token generated (attempt ${tokenAttempts + 1}): $fcmToken');
            break;
          } else {
            tokenAttempts++;
            if (tokenAttempts < maxTokenAttempts) {
              debugPrint('[FCM] Token is empty, retrying... ($tokenAttempts/$maxTokenAttempts)');
              await Future.delayed(Duration(milliseconds: 500 * tokenAttempts));
            }
          }
        } catch (e) {
          tokenAttempts++;
          debugPrint('[FCM] Error getting FCM token (attempt $tokenAttempts): $e');
          if (tokenAttempts < maxTokenAttempts) {
            await Future.delayed(Duration(milliseconds: 500 * tokenAttempts));
          }
        }
      }
      
      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint('❌ [FCM] Failed to obtain new FCM token after $maxTokenAttempts attempts.');
        return;
      }
      
      // 3. Send to both backend endpoints
      await _sendTokenToBackend(fcmToken);
    } catch (e) {
      debugPrint('[FCM] Error in token regeneration flow: $e');
      
      // Fallback: Try sending whatever token is currently available
      try {
        final currentToken = await _messaging.getToken();
        if (currentToken != null && currentToken.isNotEmpty) {
          debugPrint('[FCM] Falling back to current token: $currentToken');
          await _sendTokenToBackend(currentToken);
        }
      } catch (_) {}
    } finally {
      _isRegenerating = false;
    }
  }

  /// Ensures APNS token is available on iOS before getting FCM token.
  /// Retries up to 10 times with exponential backoff if unavailable.
  /// This is critical for iOS push notifications to work properly.
  Future<void> _ensureAPNSTokenAvailable() async {
    if (!Platform.isIOS) return;

    int attempts = 0;
    const maxAttempts = 10; // Increased from 5 to 10 for iOS reliability

    while (attempts < maxAttempts) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          debugPrint('[FCM] ✅ APNS token obtained: $apnsToken');
          return;
        } else {
          debugPrint('[FCM] APNS token is null or empty (attempt ${attempts + 1}/$maxAttempts)');
        }
      } catch (e) {
        debugPrint('[FCM] ⚠️ Error getting APNS token: $e');
      }

      attempts++;
      if (attempts < maxAttempts) {
        // Exponential backoff with longer delays for iOS reliability
        // Starts at 300ms, increases exponentially: 300, 600, 1200, 2400, etc.
        final delayMs = 300 * (1 << attempts); // 300 * 2^attempts
        debugPrint('[FCM] Retrying APNS token (attempt $attempts/$maxAttempts) after ${delayMs}ms');
        await Future.delayed(Duration(milliseconds: delayMs));
      }
    }

    debugPrint('[FCM] ⚠️ Could not obtain APNS token after $maxAttempts attempts. '
        'Notifications may not work on iOS until app restart or manual trigger.');
    // Don't throw - proceed anyway, FCM will retry internally
  }

  /// Initializes FCM on the Dart side.
  ///
  /// Assumes that:
  /// - `WidgetsFlutterBinding.ensureInitialized()` has been called.
  /// - `Firebase.initializeApp(...)` has already completed.
  Future<void> init() async {
    // 1. Request permission (Android 13+ and iOS).
    //
    // On:
    // - iOS: This will show the system notification permission dialog.
    // - Android < 13: This is effectively a no‑op (granted at install time).
    // - Android 13+: Requests the POST_NOTIFICATIONS runtime permission.
    final NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
    );

    debugPrint(
      '[FCM] Notification permission status: ${settings.authorizationStatus}',
    );

    // 1.2. Initialize Local Notifications (for foreground alerts)
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // iOS: Request permissions for local notifications
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null && response.payload!.isNotEmpty) {
          try {
            final data = jsonDecode(response.payload!) as Map<String, dynamic>;
            NotificationNavigationService.instance.handleNotificationData(data);
          } catch (e) {
            debugPrint('[FCM-Local] Error parsing notification payload: $e');
          }
        }
      },
    );

    // Check if app was launched by tapping a local notification from terminated state
    try {
      final launchDetails =
          await _localNotificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        final payloadStr = launchDetails?.notificationResponse?.payload;
        if (payloadStr != null && payloadStr.isNotEmpty) {
          final data = jsonDecode(payloadStr) as Map<String, dynamic>;
          NotificationNavigationService.instance.handleNotificationData(data);
        }
      }
    } catch (e) {
      debugPrint('[FCM-Local] Error checking app launch details: $e');
    }

    // Create Android notification channel with high importance
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _localNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      await androidImplementation?.createNotificationChannel(
        const AndroidNotificationChannel(
          'high_importance_channel',
          'High Importance Notifications',
          description: 'Used for foreground notifications',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
        ),
      );

      await androidImplementation?.createNotificationChannel(
        const AndroidNotificationChannel(
          'silent_badge_channel',
          'Silent Badge Notifications',
          description: 'Used to display unread badge counts on Android home screen',
          importance: Importance.min,
          enableVibration: false,
          playSound: false,
          showBadge: true,
        ),
      );
    }

    // 1.3. Set foreground presentation options (primarily for iOS)
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 1.5. On iOS, ensure APNS token is available before getting FCM token.
    await _ensureAPNSTokenAvailable();

    // 2. Initial token check - we don't force send here anymore to avoid 
    // potential races with SplashScreen or AuthBloc. Registration is now 
    // handled explicitly by SplashScreen on launch and AuthBloc on login.
    try {
      final String? token = await _messaging.getToken();
      if (token != null) {
        debugPrint('[FCM] Initial device token: $token');
      }
    } catch (e) {
      debugPrint('[FCM] Error getting initial FCM token: $e');
    }

    // 3. Subscribe to token refresh events and update backend.
    // We only send the new token here, we do NOT trigger another regeneration loop.
    _messaging.onTokenRefresh.listen((String newToken) {
      if (_isRegenerating) return; // Ignore if we are already in a forced flow
      debugPrint('[FCM] Token naturally refreshed: $newToken');
      _sendTokenToBackend(newToken);
    });

    // 4. Listen for foreground messages.
    //
    // These are only delivered when the app is in the foreground. For actual UI
    // notifications, you would typically integrate `flutter_local_notifications`
    // and show a local notification here. For now, we only log the payload.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final notification = message.notification;
      final title = notification?.title ?? message.data['title']?.toString();
      final body = notification?.body ?? message.data['body']?.toString();
      final type = (message.data['type'] ?? '').toString().toLowerCase();

      // Check user preferences for specific alert types before displaying
      if (type.contains('chat') || type.contains('message')) {
        final chatAlerts = await SettingsPreferencesService.getChatAlerts();
        if (!chatAlerts) return;
      } else if (type.contains('requirement')) {
        final reqAlerts =
            await SettingsPreferencesService.getRequirementAlerts();
        if (!reqAlerts) return;
      } else if (type.contains('timeline') || type.contains('post')) {
        final timelineAlerts =
            await SettingsPreferencesService.getTimelineAlerts();
        if (!timelineAlerts) return;
      }

      final playSound =
          await SettingsPreferencesService.getNotificationSound();

      // Show Real System Notification (Local)
      if (title != null && body != null) {
        final AndroidNotificationDetails androidDetails =
            AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          channelDescription: 'Used for foreground notifications',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          enableVibration: playSound,
          playSound: playSound,
          ticker: title,
        );

        final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: playSound,
          sound: playSound ? 'default' : null,
          badgeNumber: 1,
        );

        final NotificationDetails platformDetails =
            NotificationDetails(android: androidDetails, iOS: iosDetails);

        try {
          _localNotificationsPlugin.show(
            id: message.hashCode,
            title: title,
            body: body,
            notificationDetails: platformDetails,
            payload: jsonEncode(message.data),
          );
          debugPrint('[FCM-Local] Foreground notification shown: $title');
        } catch (e) {
          debugPrint('[FCM-Local] Error showing notification: $e');
        }
      }

      // Emit event for real-time count updates
      if (type.contains('chat') || type.contains('message')) {
        EventBusService.instance.emit(AppEvent(AppEventType.newChat));
      } else if (type.contains('meeting') || type.contains('p2p')) {
        EventBusService.instance.emit(AppEvent(AppEventType.newMeetingRequest));
      } else if (type.contains('connection')) {
        EventBusService.instance.emit(AppEvent(AppEventType.newConnectionRequest));
      } else {
        EventBusService.instance.emit(AppEvent(AppEventType.newNotification));
      }
    });

    // Handle notification tap navigation (background + terminated states).
    // This delegates to NotificationNavigationService which uses the global
    // rootNavigatorKey to push the appropriate screen.
    NotificationNavigationService.instance.setupInteractiveMessageHandlers();
  }
}

