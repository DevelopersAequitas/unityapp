import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Wrapper service for Firebase Analytics.
/// Ensures all analytics tracking is decoupled from direct package imports in BLoCs.
class FirebaseAnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Returns the observer for navigation tracking in MaterialApp.
  static FirebaseAnalyticsObserver get observer => 
      FirebaseAnalyticsObserver(analytics: _analytics);

  /// Initializes analytics collection settings
  static Future<void> initialize() async {
    try {
      // Completely disable Firebase Analytics event uploads in debug mode
      await _analytics.setAnalyticsCollectionEnabled(!kDebugMode);
      if (kDebugMode) {
        debugPrint('Analytics [DEBUG ONLY] collection collection is DISABLED');
      }
    } catch (e) {
      debugPrint('Firebase Analytics initialization failed: $e');
    }
  }

  /// Log a custom event with optional parameters.
  static Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    if (kDebugMode) {
      debugPrint('Analytics [DEBUG ONLY] Suppressed logEvent: "$name" with parameters: $parameters');
      return;
    }
    try {
      await _analytics.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics logEvent failed: $e');
      }
    }
  }

  /// Log a screen view event.
  static Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    if (kDebugMode) {
      debugPrint('Analytics [DEBUG ONLY] Suppressed logScreenView: "$screenName" (class: ${screenClass ?? screenName})');
      return;
    }
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics logScreenView failed: $e');
      }
    }
  }

  /// Log a button press event.
  static Future<void> logButtonPress({
    required String buttonId,
    required String screenName,
    Map<String, Object>? additionalParams,
  }) async {
    await logEvent(
      name: 'button_press',
      parameters: {
        'button_id': buttonId,
        'screen_name': screenName,
        ...?additionalParams,
      },
    );
  }

  /// Log user login event.
  static Future<void> logLogin({String? loginMethod}) async {
    if (kDebugMode) {
      debugPrint('Analytics [DEBUG ONLY] Suppressed logLogin: method = "$loginMethod"');
      return;
    }
    try {
      await _analytics.logLogin(loginMethod: loginMethod);
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics logLogin failed: $e');
      }
    }
  }

  /// Log user sign up event.
  static Future<void> logSignUp({required String signUpMethod}) async {
    if (kDebugMode) {
      debugPrint('Analytics [DEBUG ONLY] Suppressed logSignUp: method = "$signUpMethod"');
      return;
    }
    try {
      await _analytics.logSignUp(signUpMethod: signUpMethod);
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics logSignUp failed: $e');
      }
    }
  }

  /// Set user ID for tracking across sessions.
  static Future<void> setUserId(String? userId) async {
    if (kDebugMode) {
      debugPrint('Analytics [DEBUG ONLY] Suppressed setUserId: id = "$userId"');
      return;
    }
    try {
      await _analytics.setUserId(id: userId);
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics setUserId failed: $e');
      }
    }
  }

  /// Set custom user property.
  static Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {
    if (kDebugMode) {
      debugPrint('Analytics [DEBUG ONLY] Suppressed setUserProperty: "$name" = "$value"');
      return;
    }
    try {
      await _analytics.setUserProperty(name: name, value: value);
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics setUserProperty failed: $e');
      }
    }
  }

  /// Log an ad impression with ad details.
  static Future<void> logAdImpression({
    required String adId,
    required String adTitle,
    required String screenName,
    Map<String, Object>? additionalParams,
  }) async {
    await logEvent(
      name: 'ad_impression',
      parameters: {
        'ad_id': adId,
        'ad_title': adTitle,
        'screen_name': screenName,
        ...?additionalParams,
      },
    );
  }
}
