import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Wrapper service for Firebase Analytics.
/// Ensures all analytics tracking is decoupled from direct package imports in BLoCs.
class FirebaseAnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Returns the observer for navigation tracking in MaterialApp.
  static FirebaseAnalyticsObserver get observer => 
      FirebaseAnalyticsObserver(analytics: _analytics);

  /// Log a custom event with optional parameters.
  static Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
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

  /// Log user login event.
  static Future<void> logLogin({String? loginMethod}) async {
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
    try {
      await _analytics.setUserProperty(name: name, value: value);
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Analytics setUserProperty failed: $e');
      }
    }
  }
}
