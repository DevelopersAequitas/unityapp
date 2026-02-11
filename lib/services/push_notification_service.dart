import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// PushNotificationService
///
/// Centralized, reusable service that:
/// - Requests notification permission (Android 13+ and iOS).
/// - Obtains and logs the current FCM device token.
/// - Listens for token refresh events.
/// - Listens for foreground messages and logs their contents.
///
/// This service is intentionally UI‑agnostic (no navigation or dialogs)
/// so it can be safely initialized from `main.dart` during app startup.
class PushNotificationService {
  PushNotificationService._internal();

  /// Singleton instance – use `PushNotificationService.instance`.
  static final PushNotificationService instance =
      PushNotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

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

    // 2. Get the current FCM device token.
    //
    // In production, you should send this token to your backend and associate
    // it with the authenticated user so you can target this device.
    final String? token = await _messaging.getToken();
    if (token != null) {
      debugPrint('[FCM] Initial device token: $token');
    } else {
      debugPrint('[FCM] No FCM token returned (token is null).');
    }

    // 3. Subscribe to token refresh events.
    //
    // Tokens can change:
    // - When the app is reinstalled.
    // - When the user clears app data.
    // - When the security of the existing token is compromised.
    _messaging.onTokenRefresh.listen((String newToken) {
      debugPrint('[FCM] Token refreshed: $newToken');

      // TODO: In production, send the new token to your backend here.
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

