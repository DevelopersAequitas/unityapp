import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';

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

  /// Returns a stable device identifier for this app install (stored in SharedPreferences).
  Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null || deviceId.isEmpty) {
      final platform = _getPlatform();
      deviceId = '${platform}_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(_deviceIdKey, deviceId);
    }
    return deviceId;
  }

  String _getPlatform() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  /// Sends the FCM token to the backend (https://peersunity.com/api/v1/push-tokens).
  /// Only call when user is logged in (auth token present).
  Future<void> _sendTokenToBackend(String fcmToken) async {
    try {
      final deviceId = await _getOrCreateDeviceId();
      final platform = _getPlatform();
      final response = await _apiService.post(
        '/push-tokens',
        body: {
          'token': fcmToken,
          'platform': platform,
          'device_id': deviceId,
        },
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('[FCM] Push token saved successfully on backend.');
      } else {
        debugPrint(
          '[FCM] Push token API error: ${response.statusCode} ${response.body}',
        );
      }
    } catch (e, st) {
      debugPrint('[FCM] Failed to send push token to backend: $e');
      debugPrint('[FCM] $st');
    }
  }

  /// Sends the current FCM token to the backend if the user is logged in.
  /// Call this after login/register success so the backend associates the device with the user.
  Future<void> sendTokenToBackendIfLoggedIn() async {
    final authToken = await _authStorage.getToken();
    if (authToken == null || authToken.isEmpty) return;
    
    try {
      final fcmToken = await _messaging.getToken();
      if (fcmToken == null || fcmToken.isEmpty) return;
      await _sendTokenToBackend(fcmToken);
    } catch (e) {
      debugPrint('[FCM] Error sending token to backend: $e');
    }
  }

  /// Ensures APNS token is available on iOS before getting FCM token.
  /// Retries up to 5 times with exponential backoff if unavailable.
  Future<void> _ensureAPNSTokenAvailable() async {
    if (!Platform.isIOS) return;

    int attempts = 0;
    const maxAttempts = 5;

    while (attempts < maxAttempts) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          debugPrint('[FCM] APNS token obtained: $apnsToken');
          return;
        }
      } catch (e) {
        debugPrint('[FCM] Error getting APNS token: $e');
      }

      attempts++;
      if (attempts < maxAttempts) {
        final delayMs = 500 * (1 << (attempts - 1)); // exponential backoff
        debugPrint('[FCM] Retrying APNS token (attempt $attempts/$maxAttempts) after ${delayMs}ms');
        await Future.delayed(Duration(milliseconds: delayMs));
      }
    }

    debugPrint('[FCM] Warning: Could not obtain APNS token after $maxAttempts attempts');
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

    // 1.5. On iOS, ensure APNS token is available before getting FCM token.
    await _ensureAPNSTokenAvailable();

    // 2. Get the current FCM device token and send to backend if logged in.
    try {
      final String? token = await _messaging.getToken();
      if (token != null) {
        debugPrint('[FCM] Initial device token: $token');
        await sendTokenToBackendIfLoggedIn();
      } else {
        debugPrint('[FCM] No FCM token returned (token is null).');
      }
    } catch (e) {
      debugPrint('[FCM] Error getting FCM token: $e');
    }

    // 3. Subscribe to token refresh events and re-send token to backend.
    _messaging.onTokenRefresh.listen((String newToken) {
      debugPrint('[FCM] Token refreshed: $newToken');
      sendTokenToBackendIfLoggedIn();
    });

    // 4. Listen for foreground messages.
    //
    // These are only delivered when the app is in the foreground. For actual UI
    // notifications, you would typically integrate `flutter_local_notifications`
    // and show a local notification here. For now, we only log the payload.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      final title = notification?.title;
      final body = notification?.body;

      debugPrint(
        '[FCM] Foreground message received. '
        'title="$title", body="$body", data=${message.data}',
      );
    });

    // (Optional but often useful) – handle when the app was opened from a
    // terminated or background state via a notification tap. We only log here.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint(
        '[FCM] App opened from terminated by notification: '
        'id=${initialMessage.messageId}, '
        'data=${initialMessage.data}',
      );
    }

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint(
        '[FCM] Notification opened app from background. '
        'id=${message.messageId}, data=${message.data}',
      );
    });
  }
}

