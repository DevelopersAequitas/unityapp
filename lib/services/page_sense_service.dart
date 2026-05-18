import 'package:flutter/services.dart';

class PageSenseService {
  static const MethodChannel _channel = MethodChannel('com.unity.unity/zoho_pagesense');

  /// Tracks user information upon login, registration, or profile update.
  static Future<void> addUserInfo({
    required String email,
    String? firstName,
    String? phone,
  }) async {
    try {
      await _channel.invokeMethod('addUserInfo', {
        'email': email,
        'firstName': firstName,
        'phone': phone,
      });
    } on PlatformException catch (e) {
      print("Failed to add UserInfo to PageSense: '${e.message}'.");
    }
  }

  /// Tracks a custom event.
  static Future<void> addEvent(String eventName, {Map<String, dynamic>? attributes}) async {
    try {
      await _channel.invokeMethod('addEvent', {
        'eventName': eventName,
        'attributes': attributes ?? {},
      });
    } on PlatformException catch (e) {
      print("Failed to add Event to PageSense: '${e.message}'.");
    }
  }
}
