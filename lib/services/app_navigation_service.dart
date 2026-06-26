/// A lightweight singleton that lets any screen request that
/// [MainLayoutScreen] switches to a specific tab and optionally triggers
/// an action inside that tab (e.g. open the Connections list in MyPeers).
///
/// Usage from any screen:
///   AppNavigationService.instance.switchToPeersWithConnections();
class AppNavigationService {
  AppNavigationService._();
  static final AppNavigationService instance = AppNavigationService._();

  /// Called by [MainLayoutScreenState] to register its action handler.
  void Function(
    int tabIndex, {
    bool openConnections,
    int? circlesSubTab,
  })? _switchTabCallback;

  /// [MainLayoutScreenState] registers itself here in [initState].
  void register(
    void Function(
      int tabIndex, {
      bool openConnections,
      int? circlesSubTab,
    }) callback,
  ) {
    _switchTabCallback = callback;
  }

  /// [MainLayoutScreenState] unregisters in [dispose].
  void unregister() {
    _switchTabCallback = null;
  }

  /// Switch to tab [tabIndex].  If [openConnections] is true the MyPeers tab
  /// will immediately navigate to the Connections sub-list.
  void switchTab(
    int tabIndex, {
    bool openConnections = false,
    int? circlesSubTab,
  }) {
    _switchTabCallback?.call(
      tabIndex,
      openConnections: openConnections,
      circlesSubTab: circlesSubTab,
    );
  }

  /// Convenience: switch to MyPeers (tab 1) and open Connections list.
  void switchToPeersWithConnections() =>
      switchTab(1, openConnections: true);
}
