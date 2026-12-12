typedef TabSwitchHandler = void Function(
  int tabIndex, {
  String? searchQuery,
  int? circlesSubTab,
});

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

  void switchTab(int tabIndex, {String? searchQuery, int? circlesSubTab}) {
    if (_tabSwitcher != null) {
      _tabSwitcher!(tabIndex, searchQuery: searchQuery, circlesSubTab: circlesSubTab);
    }
  }
}
