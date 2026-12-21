import 'package:flutter/material.dart';
import '../router/app_router.dart';

typedef TabSwitchHandler =
    void Function(
      int tabIndex, {
      String? searchQuery,
      int? circlesSubTab,
      int? peersSubTab,
    });

/// A request to open one sub tab of the Peers tab inside Home. The Peers tab
/// may not be built yet when the request is made, so it waits here until the
/// Peers tab takes it.
class PeersSubTabRequest {
  const PeersSubTabRequest._();

  static const int nearMe = 4;

  static final ValueNotifier<int?> pending = ValueNotifier<int?>(null);
}

class AppNavigationService {
  AppNavigationService._();
  static final AppNavigationService instance = AppNavigationService._();

  TabSwitchHandler? _tabSwitcher;
  bool get hasTabSwitcher => _tabSwitcher != null;
  void registerTabSwitcher(TabSwitchHandler switcher) {
    _tabSwitcher = switcher;
  }

  void unregisterTabSwitcher() {
    _tabSwitcher = null;
  }

  void switchTab(
    int tabIndex, {
    String? searchQuery,
    int? circlesSubTab,
    int? peersSubTab,
  }) {
    if (_tabSwitcher != null) {
      _tabSwitcher!(
        tabIndex,
        searchQuery: searchQuery,
        circlesSubTab: circlesSubTab,
        peersSubTab: peersSubTab,
      );
    }
  }

  /// Shows Near Me as a sub tab of the Peers tab in Home, closing any screen
  /// on top of Home first. Without a Home on screen yet, the Peers screen is
  /// opened on its Near Me tab instead.
  void openNearMe(NavigatorState nav) {
    if (_tabSwitcher == null) {
      nav.pushNamed(
        AppRoutes.peers,
        arguments: {'initialTabIndex': PeersSubTabRequest.nearMe},
      );
      return;
    }
    nav.popUntil((r) => r.settings.name == AppRoutes.home || r.isFirst);
    switchTab(1, peersSubTab: PeersSubTabRequest.nearMe);
  }
}
