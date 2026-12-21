import 'package:flutter/foundation.dart';
import 'package:quick_actions/quick_actions.dart';
import 'deep_link_service.dart';

/// The shortcuts that appear when the app icon is pressed and held, on
/// Android and iOS: Scan Card, Record Meeting, To-do list and Near Me. A shortcut opens
/// the same screen as the matching home screen widget, through a `peersunity://`
/// link, so signed-out members and a cold start are handled like any other link.
class AppShortcutsService {
  AppShortcutsService._();

  static final AppShortcutsService instance = AppShortcutsService._();

  /// The shortcut type is also the link that it opens.
  static const String scanCard = 'scan_card';
  static const String recordMeeting = 'record_meeting';
  static const String todo = 'todo';
  static const String nearMe = 'near_me';

  /// A drawable on Android and an image in the asset catalog on iOS.
  static const Map<String, String> _icons = {
    scanCard: 'ic_shortcut_scan_card',
    recordMeeting: 'ic_shortcut_record_meeting',
    todo: 'ic_shortcut_todo',
    nearMe: 'ic_shortcut_near_me',
  };

  static const Map<String, String> _titles = {
    scanCard: 'Scan Card',
    recordMeeting: 'Record Meeting',
    todo: 'To-do list',
    nearMe: 'Near Me',
  };

  bool _started = false;

  Future<void> init() async {
    if (_started || kIsWeb) return;
    _started = true;
    try {
      const actions = QuickActions();
      await actions.initialize(_open);
      await actions.setShortcutItems([
        for (final type in _titles.keys)
          ShortcutItem(
            type: type,
            localizedTitle: _titles[type]!,
            icon: _icons[type],
          ),
      ]);
    } catch (e) {
      // Shortcuts are a convenience. The app works without them.
      debugPrint('[AppShortcuts] could not set up: $e');
    }
  }

  void _open(String type) {
    if (!_titles.containsKey(type)) return;
    DeepLinkService.instance.openUri(Uri.parse('peersunity://$type'));
  }
}
