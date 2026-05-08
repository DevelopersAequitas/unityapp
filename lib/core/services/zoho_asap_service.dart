import 'package:flutter/services.dart';

class ZohoAsapService {
  static const MethodChannel _channel = MethodChannel('com.unity.unity/zoho_asap');

  static Future<void> showHome() async {
    try {
      await _channel.invokeMethod('showHome');
    } on PlatformException catch (e) {
      print("Failed to launch Zoho ASAP: '${e.message}'.");
    }
  }
}
