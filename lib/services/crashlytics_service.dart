import 'dart:isolate';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Wrapper service for Firebase Crashlytics.
/// Handles initialization, global error trapping, and custom logging.
class CrashlyticsService {
  static final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  /// Initialize Crashlytics error handlers.
  static void initialize() {
    // Pass all uncaught "fatal" errors from the framework to Crashlytics
    FlutterError.onError = _crashlytics.recordFlutterFatalError;

    // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
    PlatformDispatcher.instance.onError = (error, stack) {
      _crashlytics.recordError(error, stack, fatal: true);
      return true;
    };

    // Catch Isolate errors if applicable
    Isolate.current.addErrorListener(RawReceivePort((List<dynamic> pair) {
      final error = pair.first;
      final stackTrace = pair.last;
      _crashlytics.recordError(error, StackTrace.fromString(stackTrace.toString()), fatal: true);
    }).sendPort);
  }

  /// Log custom non-fatal exception.
  static Future<void> recordError(dynamic exception, StackTrace? stack, {bool fatal = false, String? reason}) async {
    try {
      await _crashlytics.recordError(exception, stack, fatal: fatal, reason: reason);
    } catch (e) {
      if (kDebugMode) {
        print('Crashlytics recordError failed: $e');
      }
    }
  }

  /// Add custom log message to crash reports.
  static Future<void> log(String message) async {
    try {
      await _crashlytics.log(message);
    } catch (e) {
      if (kDebugMode) {
        print('Crashlytics log failed: $e');
      }
    }
  }

  /// Set user identifier for crash reports.
  static Future<void> setUserId(String identifier) async {
    try {
      await _crashlytics.setUserIdentifier(identifier);
    } catch (e) {
      if (kDebugMode) {
        print('Crashlytics setUserId failed: $e');
      }
    }
  }

  /// Set custom key-value pair for crash reports.
  static Future<void> setCustomKey(String key, Object value) async {
    try {
      await _crashlytics.setCustomKey(key, value);
    } catch (e) {
      if (kDebugMode) {
        print('Crashlytics setCustomKey failed: $e');
      }
    }
  }
}
