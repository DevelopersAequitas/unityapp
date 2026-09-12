import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/models/event_popup_model.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/services/notification_navigation_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/event_popup_bottom_sheet.dart';
import 'package:unity/widgets/home_drawer.dart';
import 'package:unity/features/ads/data/repositories_impl/ads_repository_impl.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/features/home/presentation/widgets/home_feed.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/features/home/presentation/widgets/expandable_post_fab.dart';

import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';

import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_event.dart';
import 'package:unity/features/peers/presentation/screens/my_peers_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';

import 'package:unity/features/circles/presentation/screens/circles_screen.dart';
import 'package:unity/features/circles/presentation/bloc/circles_bloc.dart';
import 'package:unity/features/circles/data/repositories_impl/circle_repository_impl.dart';
import 'package:unity/features/circles/data/datasources/circle_remote_data_source.dart';
import 'package:unity/features/circles/domain/usecases/get_my_circles_usecase.dart';
import 'package:unity/features/circles/domain/usecases/get_my_join_requests_usecase.dart';
import 'package:unity/features/circles/domain/usecases/get_all_circles_usecase.dart';

import 'package:unity/features/highlights/presentation/screens/highlights_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';

import 'package:unity/services/event_bus_service.dart';

import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/services/permission_flow_service.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:upgrader/upgrader.dart';
import 'package:unity/services/app_upgrader_service.dart';
import 'package:unity/services/app_update_manager.dart';
import 'package:unity/services/version_check_service.dart';
import 'package:unity/services/app_config_service.dart';

/// Set to `true` to always show the event popup on every app start,
/// ignoring the SharedPreferences "already seen" flag (debug/testing only).
// const bool _kDebugAlwaysShowEventPopup = true;

class MainLayoutScreen extends StatefulWidget {
  final int initialIndex;

  const MainLayoutScreen({super.key, this.initialIndex = 0});

  /// Global key so any screen deep in the nav stack can reach MainLayoutScreenState.
  static final GlobalKey<MainLayoutScreenState> mainLayoutKey =
      GlobalKey<MainLayoutScreenState>();

  @override
  State<MainLayoutScreen> createState() => MainLayoutScreenState();
}

class MainLayoutScreenState extends State<MainLayoutScreen>
    with WidgetsBindingObserver {
  /// Tracks if an event/ad popup has already been shown in the current app session.
  /// Ensures popup appears ONLY ONCE when the app is opened/restarted, not randomly during usage.
  static bool _hasShownEventPopupThisSession = false;

  late int _currentIndex;
  StreamSubscription<Map<String, dynamic>>? _eventPopupSubscription;
  bool _hasShownWelcomeDialog = false;
  bool _isPermissionFlowActive = false;
  bool _isEventPopupPending = false;
  EventPopupModel? _pendingEventPopup;
  StreamSubscription<dynamic>? _eventSubscription;
  late HomeBloc _homeBloc;
  late ProfileBloc _profileBloc;
  late UserStatusBloc _userStatusBloc;

  final GlobalKey<HomeFeedState> _homeFeedKey = GlobalKey<HomeFeedState>();

  /// Fires `true` whenever we want the MyPeers tab to open its Connections list.
  final ValueNotifier<bool> _openConnectionsNotifier = ValueNotifier(false);

  /// Fires the sub-tab index whenever we want the Circles tab to switch to a specific sub-tab.
  final ValueNotifier<int?> _circlesSubTabNotifier = ValueNotifier<int?>(null);

  late final Widget _homeScreen;
  late final Widget _peersScreen;
  late final Widget _circlesScreen;
  late final Widget _highlightsScreen;

  List<int> _getEnabledPageTabIndices() {
    final list = <int>[];
    if (AppConfigService.instance.isFeatureEnabled('community_feed')) list.add(0);
    if (AppConfigService.instance.isFeatureEnabled('peers')) list.add(1);
    if (AppConfigService.instance.isFeatureEnabled('circles')) list.add(3);
    if (AppConfigService.instance.isFeatureEnabled('highlights')) list.add(4);
    return list;
  }

  List<Widget> get _screens {
    final screens = <Widget>[];
    if (AppConfigService.instance.isFeatureEnabled('community_feed')) {
      screens.add(_homeScreen);
    }
    if (AppConfigService.instance.isFeatureEnabled('peers')) {
      screens.add(_peersScreen);
    }
    if (AppConfigService.instance.isFeatureEnabled('circles')) {
      screens.add(_circlesScreen);
    }
    if (AppConfigService.instance.isFeatureEnabled('highlights')) {
      screens.add(_highlightsScreen);
    }
    return screens;
  }

  late final PageController _pageController = PageController(
    initialPage: _tabIndexToPageIndex(widget.initialIndex),
  );

  PageController get pageController => _pageController;

  bool _isPushingProfile = false;

  void _openOwnProfile() async {
    if (_isPushingProfile) return;
    _isPushingProfile = true;
    HapticFeedback.mediumImpact();
    await Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ProfileScreen(isOwnProfile: true),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(-1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
    _isPushingProfile = false;
  }

  int _tabIndexToPageIndex(int tabIndex) {
    final pageTabs = _getEnabledPageTabIndices();
    final idx = pageTabs.indexOf(tabIndex);
    if (idx != -1) return idx;
    return 0; // Fallback/default for Plus (index 2) or disabled tab
  }

  int _pageIndexToTabIndex(int pageIndex) {
    final pageTabs = _getEnabledPageTabIndices();
    if (pageIndex >= 0 && pageIndex < pageTabs.length) {
      return pageTabs[pageIndex];
    }
    return pageTabs.isNotEmpty ? pageTabs.first : 0;
  }

  void _onPageChanged(int pageIndex) {
    final tabIndex = _pageIndexToTabIndex(pageIndex);
    if (_currentIndex == tabIndex) return;
    setState(() {
      _currentIndex = tabIndex;
    });

    final tabNames = {
      0: 'HomeFeedScreen',
      1: 'MyPeersScreen',
      3: 'CirclesScreen',
      4: 'HighlightsScreen',
    };
    final screenName = tabNames[tabIndex] ?? 'UnknownTab';
    FirebaseAnalyticsService.logScreenView(screenName: screenName);
  }

  Future<void> _showEventPopupIfReady(EventPopupModel popup) async {
    if (_hasShownEventPopupThisSession) return;

    // Check if force update is required
    final isForceUpdate = await VersionCheckService.isForceUpdateRequired();
    if (isForceUpdate) {
      debugPrint(
        '[MainLayoutScreen] Suppressing event popup since force update is required.',
      );
      return;
    }

    if (_isPermissionFlowActive) {
      _isEventPopupPending = true;
      _pendingEventPopup = popup;
      return;
    }

    if (!mounted) return;
    _hasShownEventPopupThisSession = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventPopupBottomSheet(popup: popup, onClose: () {}),
    );
  }

  bool _isPopupExpired(EventPopupModel popup) {
    final dateStr = (popup.endDatetime != null && popup.endDatetime!.isNotEmpty)
        ? popup.endDatetime
        : popup.startDatetime;

    if (dateStr != null && dateStr.isNotEmpty) {
      try {
        final eventDate = DateTime.parse(dateStr);
        if (eventDate.isBefore(DateTime.now())) {
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// Handles incoming real‑time event popup payloads.
  void _handleEventPopup(Map<String, dynamic> payload) async {
    if (_hasShownEventPopupThisSession) return;
    try {
      final popup = EventPopupModel.fromJson(payload);
      // Check if popup should be shown.
      if (!popup.showPopup) return;

      // Check if popup is expired
      if (_isPopupExpired(popup)) return;

      await _showEventPopupIfReady(popup);
    } catch (e) {
      debugPrint('[MainLayoutScreen] _handleEventPopup error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Individual popup fetchers — each returns a popup or null if unavailable.
  // ---------------------------------------------------------------------------

  // Future<EventPopupModel?> _fetchNextEventPopup() async {
  //   try {
  //     final popups = await EventService().fetchEventPopups();
  //     final activePopups = popups.where((p) => p.showPopup && !_isPopupExpired(p)).toList();
  //     if (activePopups.isEmpty) return null;

  //     final prefs = await SharedPreferences.getInstance();
  //     final lastIndex = prefs.getInt('event_popup_cycle_index') ?? -1;
  //     final int nextIndex = ((lastIndex + 1) % activePopups.length).toInt();
  //     await prefs.setInt('event_popup_cycle_index', nextIndex);

  //     debugPrint('[MainLayoutScreen] Event popup: index $nextIndex / ${activePopups.length}');
  //     return activePopups[nextIndex];
  //   } catch (e) {
  //     debugPrint('[MainLayoutScreen] _fetchNextEventPopup error: $e');
  //     return null;
  //   }
  // }

  // Future<EventPopupModel?> _fetchNextCircularPopup() async {
  //   try {
  //     final response = await ApiService().get('/circulars', requiresAuth: true);
  //     if (response.statusCode != 200) return null;

  //     final body = jsonDecode(response.body) as Map<String, dynamic>;
  //     if (body['success'] != true) return null;

  //     final data = body['data'] as Map<String, dynamic>?;
  //     final items = data?['items'] as List<dynamic>? ?? [];
  //     final circulars = items.whereType<Map<String, dynamic>>().toList();
  //     if (circulars.isEmpty) return null;

  //     final prefs = await SharedPreferences.getInstance();
  //     final lastIndex = prefs.getInt('circular_popup_cycle_index') ?? -1;
  //     final int nextIndex = ((lastIndex + 1) % circulars.length).toInt();
  //     await prefs.setInt('circular_popup_cycle_index', nextIndex);

  //     final circular = circulars[nextIndex];
  //     final circularId = (circular['id'] ?? '').toString();
  //     final title = (circular['title'] ?? 'Official Circular').toString();
  //     final summary = (circular['summary'] ?? circular['content'] ?? '').toString();
  //     final category = (circular['category'] ?? 'Official Circular').toString();
  //     final imageUrl = circular['imageUrl']?.toString() ?? circular['image_url']?.toString();

  //     debugPrint('[MainLayoutScreen] Circular popup: index $nextIndex / ${circulars.length}: $title');
  //     return EventPopupModel(
  //       eventId: circularId,
  //       eventName: title,
  //       circleName: category,
  //       eventType: 'Circular',
  //       circleId: '',
  //       imageUrl: imageUrl,
  //       showPopup: true,
  //       realtimePopup: false,
  //       popupTitle: title,
  //       popupMessage: summary,
  //       popupActionUrl: null,
  //       popupVersion: 1,
  //       alreadySeen: false,
  //       updatedAt: DateTime.now(),
  //     );
  //   } catch (e) {
  //     debugPrint('[MainLayoutScreen] _fetchNextCircularPopup error: $e');
  //     return null;
  //   }
  // }

  Future<EventPopupModel?> _fetchNextAdPopup() async {
    try {
      final ads = await AdsRepositoryImpl().getAds();
      if (ads.isEmpty) return null;

      final prefs = await SharedPreferences.getInstance();
      final lastIndex = prefs.getInt('ad_popup_cycle_index') ?? -1;
      final int nextIndex = ((lastIndex + 1) % ads.length).toInt();
      await prefs.setInt('ad_popup_cycle_index', nextIndex);

      final ad = ads[nextIndex];
      debugPrint(
        '[MainLayoutScreen] Ad popup: index $nextIndex / ${ads.length}: ${ad.title}',
      );
      final adPopup = EventPopupModel(
        eventId: ad.id,
        eventName: ad.title,
        circleName: 'Sponsored',
        eventType: 'Ad',
        circleId: '',
        imageUrl: ad.imageUrl,
        showPopup: true,
        realtimePopup: false,
        popupTitle: ad.title.isNotEmpty ? ad.title : 'Sponsored Announcement',
        popupMessage: ad.description,
        popupActionUrl: ad.actionUrl,
        popupVersion: 1,
        alreadySeen: false,
        updatedAt: DateTime.now(),
      );
      debugPrint(
        '[MainLayoutScreen] Displaying Ad Popup index $nextIndex: ${ad.title}',
      );
      if (mounted && !_hasShownEventPopupThisSession) {
        await _showEventPopupIfReady(adPopup);
      }
      return adPopup;
    } catch (e) {
      debugPrint('[MainLayoutScreen] _fetchNextAdPopup error: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Round-robin master rotation: Event(0) → Circular(1) → Ad(2) → repeat.
  // Each app open advances the master index by 1 and tries that type first.
  // If that type has no data, falls through to the remaining types in order.
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    final enabledPageTabs = _getEnabledPageTabIndices();
    if (widget.initialIndex != 2 && !enabledPageTabs.contains(widget.initialIndex)) {
      _currentIndex = enabledPageTabs.isNotEmpty ? enabledPageTabs.first : 0;
    } else {
      _currentIndex = widget.initialIndex;
    }
    AppConfigService.instance.addListener(_onAppConfigChanged);
    WidgetsBinding.instance.addObserver(this);

    // Initialize realtime service and check for updates after first frame to allow async calls.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _checkForForceUpdateOnHome();
      await RealtimeService().init();
      // Listen for real‑time popup events.
      _eventPopupSubscription = RealtimeService().eventPopupStream.listen(
        _handleEventPopup,
      );

      if (_hasShownEventPopupThisSession) return;

      // Wait 2s for other startup modals (permission flow, welcome dialog) to settle.
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted || _hasShownEventPopupThisSession) return;
      // Fetch the current popup configuration via HTTP on app start.
      debugPrint('[MainLayoutScreen] Fetching event popups...');
      final popups = await EventService().fetchEventPopups();
      debugPrint(
        '[MainLayoutScreen] fetchEventPopups result count: ${popups.length}',
      );
      if (!mounted || _hasShownEventPopupThisSession) return;
      if (popups.isNotEmpty) {
        final activePopups = popups
            .where((p) => p.showPopup && !_isPopupExpired(p))
            .toList();
        if (activePopups.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final lastCycleIndex = prefs.getInt('event_popup_cycle_index') ?? -1;
          final int nextCycleIndex =
              ((lastCycleIndex + 1) % activePopups.length).toInt();

          await prefs.setInt('event_popup_cycle_index', nextCycleIndex);

          final popupToShow = activePopups[nextCycleIndex];
          debugPrint(
            '[MainLayoutScreen] Cycling event popups: showing index $nextCycleIndex out of ${activePopups.length} active events: ${popupToShow.eventName}',
          );

          if (mounted && !_hasShownEventPopupThisSession) {
            await _showEventPopupIfReady(popupToShow);
          }
        } else {
          await _fetchNextAdPopup();
        }
      } else {
        await _fetchNextAdPopup();
      }
    });

    // Register with AppNavigationService so any screen can switch tabs.
    AppNavigationService.instance.register((
      tabIndex, {
      bool openConnections = false,
      int? circlesSubTab,
      String? searchQuery,
    }) {
      switchToPeersTab(
        index: tabIndex,
        openConnections: openConnections,
        circlesSubTab: circlesSubTab,
        searchQuery: searchQuery,
      );
    });

    _homeScreen = HomeScreen(isNestedTab: true, feedKey: _homeFeedKey);
    _peersScreen = MyPeersScreen(
      isNestedTab: true,
      openConnectionsNotifier: _openConnectionsNotifier,
    );
    _circlesScreen = BlocProvider(
      create: (context) {
        final remoteDataSource = CircleRemoteDataSourceImpl(ApiService());
        final repository = CircleRepositoryImpl(remoteDataSource);
        return CirclesBloc(
          getMyCirclesUseCase: GetMyCirclesUseCase(repository),
          getMyJoinRequestsUseCase: GetMyJoinRequestsUseCase(repository),
          getAllCirclesUseCase: GetAllCirclesUseCase(repository),
          circleRemoteDataSource: remoteDataSource,
        );
      },
      child: CirclesScreen(
        isNestedTab: true,
        subTabNotifier: _circlesSubTabNotifier,
      ),
    );
    _highlightsScreen = const HighlightsScreen(isNestedTab: true);

    // Capture blocs to use in dispose safely
    _homeBloc = context.read<HomeBloc>();
    _profileBloc = context.read<ProfileBloc>();
    _userStatusBloc = context.read<UserStatusBloc>();

    // Start real-time updates for counts
    _homeBloc.add(const StartAutoRefresh());

    // Immediately fetch home stats (especially useful after login)
    _homeBloc.add(const FetchHomeStats(silent: false));

    // Refresh posts feed immediately to ensure fresh content after login
    context.read<PostFeedBloc>().add(const RefreshPostsEvent());

    // Update online status
    context.read<UserStatusBloc>().add(const UpdateMyStatus(isOnline: true));

    // Listen for global events (like foreground notifications)
    _eventSubscription = EventBusService.instance.eventStream.listen((event) {
      // Logic for future events can go here
    });

    // Debug: show welcome creative dialog with real profile data (Disabled as per user request)
    // _showWelcomeDialogWhenProfileReady();

    // Explicitly trigger profile load to ensure we get the membership status immediately
    _profileBloc.add(const LoadProfileEvent(isOwnProfile: true));

    // Pre-warm members cache when landing on MainLayoutScreen
    MembersCacheService.instance.preWarm();

    // Log the initial tab screen view
    final tabNames = {
      0: 'HomeFeedScreen',
      1: 'MyPeersScreen',
      2: 'ActivitiesBottomSheet',
      3: 'CirclesScreen',
      4: 'HighlightsScreen',
    };
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final screenName = tabNames[_currentIndex] ?? 'UnknownTab';
      FirebaseAnalyticsService.logScreenView(screenName: screenName);

      // Mark app as ready to handle pending/incoming notification redirects immediately on first frame
      NotificationNavigationService.instance.setAppReadyForNavigation(true);

      // Trigger the sequential permission onboarding flow
      if (mounted) {
        setState(() {
          _isPermissionFlowActive = true;
        });
        await PermissionFlowService.instance.checkAndShowOnboarding(context);
        if (mounted) {
          setState(() {
            _isPermissionFlowActive = false;
          });
          _triggerWelcomeDialogIfReady();
        }
      }

      // If contact permission is already granted, trigger an upload on launch to ensure synchronization
      ContactsService.hasPermission().then((granted) {
        debugPrint(
          '[MainLayoutScreen] Checking contact permission on launch. Granted: $granted',
        );
        if (granted) {
          ContactsService.uploadContacts();
        }
      });
    });
  }

  void _triggerWelcomeDialogIfReady() {
    if (_isPermissionFlowActive) return;

    final currentState = _profileBloc.state;
    if (currentState is ProfileSuccess && !_hasShownWelcomeDialog) {
      _hasShownWelcomeDialog = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showWelcomeDialogFromProfile(currentState.profile);
      });
    }

    // Also trigger pending event popup if onboarding finished
    if (_isEventPopupPending && _pendingEventPopup != null) {
      _isEventPopupPending = false;
      final popup = _pendingEventPopup!;
      _pendingEventPopup = null;

      if (_hasShownEventPopupThisSession) return;

      // Delay showing the event popup slightly so it doesn't overlap welcome dialog transition
      Future.delayed(const Duration(seconds: 4), () async {
        if (mounted && !_hasShownEventPopupThisSession) {
          await _showEventPopupIfReady(popup);
        }
      });
    }
  }

  void _checkForForceUpdateOnHome() async {
    try {
      await AppUpdateManager.checkAndProcessUpdates(context);
    } catch (e) {
      debugPrint('[MainLayoutScreen] _checkForForceUpdateOnHome error: $e');
    }
  }

  /// Waits for [ProfileBloc] to emit [ProfileSuccess], then shows the
  /// welcome creative dialog with the real user's data.
  void _showWelcomeDialogFromProfile(
    dynamic profile, // ProfileEntity
  ) {
    // Disabled welcome dialog on app start per user request
    return;
  }

  @override
  void dispose() {
    _pageController.dispose();
    AppConfigService.instance.removeListener(_onAppConfigChanged);
    NotificationNavigationService.instance.setAppReadyForNavigation(false);
    _eventPopupSubscription?.cancel();
    _eventSubscription?.cancel();
    _openConnectionsNotifier.dispose();
    _circlesSubTabNotifier.dispose();

    _homeBloc.add(const StopAutoRefresh());
    AppNavigationService.instance.unregister();
    // Set offline status on dispose (best effort)
    _userStatusBloc.add(const UpdateMyStatus(isOnline: false));
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Resume real-time updates and trigger immediate refresh
      _homeBloc.add(const StartAutoRefresh());
      if (mounted) {
        context.read<PostFeedBloc>().add(const RefreshPostsEvent());
        context.read<UserStatusBloc>().add(
          const UpdateMyStatus(isOnline: true),
        );
        context.read<UserStatusBloc>().add(const FetchConnectionsStatus());
      }
      _homeBloc.add(const FetchHomeStats(silent: true));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      // Stop updates when app is in background to save battery/data
      _homeBloc.add(const StopAutoRefresh());
      context.read<UserStatusBloc>().add(const UpdateMyStatus(isOnline: false));
    }
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      FirebaseAnalyticsService.logScreenView(
        screenName: 'ActivitiesBottomSheet',
      );
      showActivitiesBottomSheet(context);
      return;
    }
    if (index == 0 && _currentIndex == 0) {
      _homeFeedKey.currentState?.scrollToTop();
    }
    if (index == 1) {
      AppNavigationService.instance.searchQueryNotifier.value = '';
    }

    final pageIndex = _tabIndexToPageIndex(index);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(pageIndex);
    }

    setState(() {
      _currentIndex = index;
    });

    final tabNames = {
      0: 'HomeFeedScreen',
      1: 'MyPeersScreen',
      3: 'CirclesScreen',
      4: 'HighlightsScreen',
    };
    final screenName = tabNames[index] ?? 'UnknownTab';
    FirebaseAnalyticsService.logScreenView(screenName: screenName);
  }

  void _onAppConfigChanged() {
    if (!mounted) return;
    final enabledTabs = _getEnabledPageTabIndices();
    if (_currentIndex != 2 && !enabledTabs.contains(_currentIndex)) {
      if (enabledTabs.isNotEmpty) {
        changeTab(enabledTabs.first);
      }
    } else {
      setState(() {});
    }
  }

  void changeTab(int index, {int? connectionsTab, bool? connectionsShowOnly}) {
    final pageIndex = _tabIndexToPageIndex(index);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(pageIndex);
    }
    setState(() {
      _currentIndex = index;
    });

    final tabNames = {
      0: 'HomeFeedScreen',
      1: 'MyPeersScreen',
      2: 'ActivitiesBottomSheet',
      3: 'CirclesScreen',
      4: 'HighlightsScreen',
    };
    final screenName = tabNames[index] ?? 'UnknownTab';
    FirebaseAnalyticsService.logScreenView(screenName: screenName);
  }

  /// Switch to tab [index] (default: 1 = MyPeers).
  /// If [openConnections] is true the MyPeers tab will immediately navigate
  /// to the Connections sub-list without pushing a new route.
  void switchToPeersTab({
    int index = 1,
    bool openConnections = false,
    int? circlesSubTab,
    String? searchQuery,
  }) {
    final pageIndex = _tabIndexToPageIndex(index);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(pageIndex);
    }
    setState(() {
      _currentIndex = index;
    });
    if (openConnections) {
      // Fire the notifier; MyPeersScreen is already alive in the PageView
      // and will react to this in its ValueNotifier listener.
      _openConnectionsNotifier.value = true;
      // Reset after one frame so repeated taps work correctly.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openConnectionsNotifier.value = false;
      });
    }
    if (circlesSubTab != null) {
      _circlesSubTabNotifier.value = circlesSubTab;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _circlesSubTabNotifier.value = null;
      });
    }
    if (searchQuery != null) {
      AppNavigationService.instance.searchQueryNotifier.value = searchQuery;
    }
    final tabNames = {
      0: 'HomeFeedScreen',
      1: 'MyPeersScreen',
      3: 'CirclesScreen',
      4: 'HighlightsScreen',
    };
    FirebaseAnalyticsService.logScreenView(
      screenName: tabNames[index] ?? 'UnknownTab',
    );
  }

  DateTime? _lastBackPressTime;

  Future<bool> _onWillPop() async {
    final now = DateTime.now();

    if (_currentIndex != 0) {
      final pageIndex = _tabIndexToPageIndex(0);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(pageIndex);
      }
      setState(() {
        _currentIndex = 0;
      });
      return false;
    }

    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      if (mounted) {
        AppSnackBar.show(context, message: 'Press Back Again To Exit');
      }
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          SystemNavigator.pop();
        }
      },
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, homeState) {
          return UpgradeAlert(
            upgrader: AppUpgraderService.getUpgrader(),
            child: Scaffold(
              key: _scaffoldKey,
              extendBody: true,
              drawer: const HomeDrawer(),
              floatingActionButton: _currentIndex == 0
                  ? ExpandablePostFAB(
                      onTap: () async {
                        final postFeedBloc = context.read<PostFeedBloc>();
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CreatePostScreen(),
                          ),
                        );
                        if (result == true && mounted) {
                          postFeedBloc.add(const RefreshPostsEvent());
                        }
                      },
                    )
                  : null,
              body: NotificationListener<ScrollNotification>(
                onNotification: (ScrollNotification notification) {
                  if (notification is OverscrollNotification &&
                      notification.depth == 0) {
                    if (_currentIndex == 0 && notification.overscroll < -5.0) {
                      _openOwnProfile();
                    }
                  }
                  return false;
                },
                child: PageView(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  physics: const PageScrollPhysics(),
                  children: _screens,
                ),
              ),
              bottomNavigationBar: BottomNavBar(
                currentIndex: _currentIndex,
                onTap: _onTabTapped,
                requestsCount: homeState.connectionRequestsCount,
                alertsCount: homeState.meetingRequestsCount,
              ),
            ),
          );
        },
      ),
    );
  }
}
