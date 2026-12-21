import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds a Peers widget to the home screen from inside the app.
///
/// Android lets an app ask for this: the phone shows its own "Add to home
/// screen" box and the member picks the spot. iPhone does not allow it at all,
/// so there the member adds the widget by hand and the app only explains how.
class HomeWidgetPinService {
  const HomeWidgetPinService();

  static const MethodChannel _channel = MethodChannel(
    'com.peers.peersunity/home_widgets',
  );

  /// True when this phone's launcher accepts a widget added by the app.
  Future<bool> canPin() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('canPin') ?? false;
      debugPrint('[HomeWidgetPin] launcher can add a widget: $ok');
      return ok;
    } on PlatformException catch (e) {
      debugPrint('[HomeWidgetPin] canPin failed: $e');
      return false;
    } on MissingPluginException {
      // The app was updated without a full rebuild, so the Android side is
      // missing. Stop the app and run it again.
      debugPrint('[HomeWidgetPin] Android side missing: do a full rebuild');
      return false;
    }
  }

  /// Asks the phone to add [widget]: scan_card, record_meeting, todo or near_me.
  /// True when the phone is showing its add box.
  Future<bool> pin(String widget) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final ok =
          await _channel.invokeMethod<bool>('pin', {'widget': widget}) ?? false;
      debugPrint('[HomeWidgetPin] asked the phone to add "$widget": $ok');
      return ok;
    } on PlatformException catch (e) {
      debugPrint('[HomeWidgetPin] pin failed: $e');
      return false;
    } on MissingPluginException {
      debugPrint('[HomeWidgetPin] Android side missing: do a full rebuild');
      return false;
    }
  }
}
