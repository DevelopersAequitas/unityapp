import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/models/event_popup_model.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/services/realtime_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/event_popup_bottom_sheet.dart';
import 'package:unity/widgets/home_drawer.dart';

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
import 'package:unity/features/welcome_creative/presentation/widgets/welcome_creative_dialog.dart';
 
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/services/permission_flow_service.dart';
import 'package:unity/services/contacts_service.dart'; 
import 'package:unity/services/notification_navigation_service.dart';
import 'package:unity/widgets/update_dialogs.dart';
import 'package:unity/services/version_check_service.dart';


/// Set to `true` to show the welcome creative dialog on every app
/// restart (debug/testing only). Set to `false` for production.
const bool _kDebugShowWelcomeCreative = false;

/// Set to `true` to force show the premium update dialog on app start for testing.
const bool _kDebugForceUpdateDialog = false;

/// Set to `true` to force the 'Charter Investor' theme/tier for testing
/// the welcome creative visuals.
const bool _kDebugForceCharteredTier = false;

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
  late final List<Widget> _screens;

  /// Fires `true` whenever we want the MyPeers tab to open its Connections list.
  final ValueNotifier<bool> _openConnectionsNotifier = ValueNotifier(false);

  /// Fires the sub-tab index whenever we want the Circles tab to switch to a specific sub-tab.
  final ValueNotifier<int?> _circlesSubTabNotifier = ValueNotifier<int?>(null);

  void _showEventPopupIfReady(EventPopupModel popup) {
    if (_isPermissionFlowActive) {
      _isEventPopupPending = true;
      _pendingEventPopup = popup;
      return;
    }

    if (!mounted) return;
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
    try {
      final popup = EventPopupModel.fromJson(payload);
      // Check if popup should be shown.
      if (!popup.showPopup) return;

      // Check if popup is expired
      if (_isPopupExpired(popup)) return;

      // Ignore alreadySeen check to allow looping
      // final prefs = await SharedPreferences.getInstance();
      // final alreadySeen = prefs.getBool(popup.seenKey) ?? false;
      // if (alreadySeen) return;

      _showEventPopupIfReady(popup);
    } catch (e) {
      debugPrint('[MainLayoutScreen] _handleEventPopup error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);

    // Initialize realtime service after first frame to allow async calls.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await RealtimeService().init();
      // Listen for real‑time popup events.
      _eventPopupSubscription = RealtimeService().eventPopupStream.listen(
        _handleEventPopup,
      );
      // Wait 2s for other startup modals (permission flow, welcome dialog) to settle.
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      // Fetch the current popup configuration via HTTP on app start.
      debugPrint('[MainLayoutScreen] Fetching event popups...');
      final popups = await EventService().fetchEventPopups();
      debugPrint(
        '[MainLayoutScreen] fetchEventPopups result count: ${popups.length}',
      );
      if (!mounted) return;
      if (popups.isNotEmpty) {
        final activePopups = popups.where((p) => p.showPopup && !_isPopupExpired(p)).toList();
        if (activePopups.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final lastCycleIndex = prefs.getInt('event_popup_cycle_index') ?? -1;
          final int nextCycleIndex = ((lastCycleIndex + 1) % activePopups.length).toInt();

          await prefs.setInt('event_popup_cycle_index', nextCycleIndex);

          final popupToShow = activePopups[nextCycleIndex];
          debugPrint(
            '[MainLayoutScreen] Cycling event popups: showing index $nextCycleIndex out of ${activePopups.length} active events: ${popupToShow.eventName}',
          );

          if (mounted) {
            _showEventPopupIfReady(popupToShow);
          }
        }
      } else {
        debugPrint('[MainLayoutScreen] Event popups count was 0 or null');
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

    _screens = [
      HomeScreen(isNestedTab: true, feedKey: _homeFeedKey),
      MyPeersScreen(
        isNestedTab: true,
        openConnectionsNotifier: _openConnectionsNotifier,
      ),
      const SizedBox.shrink(), // Index 2 is the exact placeholder for the Plus icon
      BlocProvider(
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
      ),
      const HighlightsScreen(isNestedTab: true),
    ];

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

    // Debug: show welcome creative dialog with real profile data
    _showWelcomeDialogWhenProfileReady();

    // Check for profile completion and force navigation if needed
    _checkProfileCompletion();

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

      // Mark app as ready to handle pending/incoming notification redirects
      NotificationNavigationService.instance.setAppReadyForNavigation(true);

      // If contact permission is already granted, trigger an upload on launch to ensure synchronization
      ContactsService.hasPermission().then((granted) {
        debugPrint(
          '[MainLayoutScreen] Checking contact permission on launch. Granted: $granted',
        );
        if (granted) {
          ContactsService.uploadContacts();
        }
      });

      // Trigger the premium force update check after app loads on home tab
      _checkForForceUpdateOnHome();
    });
  }

  /// Checks if the profile is complete and forces navigation to [ProfileScreen] if not.
  void _checkProfileCompletion() {
    late StreamSubscription<ProfileState> sub;
    sub = _profileBloc.stream.listen((state) {
      if (state is ProfileSuccess && mounted) {
        if (!state.profile.isComplete) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(isOwnProfile: true),
                ),
              ).then((result) {
                // If they came back without completing (result != true),
                // we might want to re-trigger the check or allow it based on user requirement.
                // The requirement says "from dialog it will go as well", so we just push again
                // if they didn't complete and they are on a screen that requires it.
              });
            }
          });
        }
        sub.cancel();
      }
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

      // Delay showing the event popup slightly so it doesn't overlap welcome dialog transition
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => EventPopupBottomSheet(popup: popup, onClose: () {}),
          );
        }
      });
    }
  }

  void _checkForForceUpdateOnHome() async {
    // If the debug override flag is enabled, delay slightly and show the dialog immediately
    if (_kDebugForceUpdateDialog) {
      await Future.delayed(const Duration(seconds: 5));
      if (!mounted) return;
      await UpdateDialogs.showForceUpdateDialog(
        context,
        title: 'Update Required',
        message: 'For a better, faster, and more secure experience, install the latest version.',
        appStoreUrl: null,
        playStoreUrl: null,
      );
      return;
    }

    try {
      final updateInfo = await VersionCheckService.getUpdateInfo();
      if (updateInfo != null && updateInfo.isForceUpdateRequired && mounted) {
        await UpdateDialogs.showForceUpdateDialog(
          context,
          title: 'Update Required',
          message: 'For a better, faster, and more secure experience, install the latest version.',
          appStoreUrl: updateInfo.appStoreUrl,
          playStoreUrl: updateInfo.playStoreUrl,
        );
      }
    } catch (e) {
      debugPrint('[MainLayoutScreen] _checkForForceUpdateOnHome error: $e');
    }
  }

  /// Waits for [ProfileBloc] to emit [ProfileSuccess], then shows the
  /// welcome creative dialog with the real user's data.
  void _showWelcomeDialogWhenProfileReady() {
    // Listen for profile loaded state
    final currentState = _profileBloc.state;

    // If profile is already loaded, show immediately if permission flow is not active
    if (currentState is ProfileSuccess && !_hasShownWelcomeDialog) {
      _triggerWelcomeDialogIfReady();
      return;
    }

    // Otherwise listen for the first ProfileSuccess emission
    late StreamSubscription<ProfileState> sub;
    sub = _profileBloc.stream.listen((state) {
      if (state is ProfileSuccess && !_hasShownWelcomeDialog && mounted) {
        if (!_isPermissionFlowActive) {
          _hasShownWelcomeDialog = true;
          _showWelcomeDialogFromProfile(state.profile);
          sub.cancel();
        } else {
          // Cancel sub because onboarding flow completion will trigger it later
          sub.cancel();
        }
      }
    });
  }

  void _showWelcomeDialogFromProfile(
    dynamic profile, // ProfileEntity
  ) async {
    final status = profile.membershipStatus;

    // 1. Filter: Don't show anything for free or trial users (unless debug is enabled)
    if (!_kDebugShowWelcomeCreative && (status == null ||
        status.toLowerCase().contains('free') ||
        status.toLowerCase().contains('trial'))) {
      return;
    }

    final tier = _mapMembershipTier(status);
    final name = profile.fullName ?? '';
    final designation = profile.designation ?? '';
    final company = profile.companyName ?? '';
    final avatar = profile.avatar;
    final companyCategory =
        profile.category ?? profile.businessSubCategory ?? '';

    // 2. Persistance: Check if we've already shown the creative for this specific status
    final prefs = await SharedPreferences.getInstance();
    final storageKey =
        'welcome_creative_shown_${status.toLowerCase().replaceAll(' ', '_')}';
    final hasBeenShown = prefs.getBool(storageKey) ?? false;

    // 3. Logic: Show if it's the first time OR if the debug flag is enabled
    if (!hasBeenShown || _kDebugShowWelcomeCreative) {
      // Mark as shown immediately (or after delay, but best to mark now to avoid race)
      if (!hasBeenShown && !_kDebugShowWelcomeCreative) {
        await prefs.setBool(storageKey, true);
      }

      // Wait for 3 seconds after profile/home is ready
      await Future.delayed(const Duration(seconds: 3));

      if (!mounted) return;

      WelcomeCreativeDialog.show(
        context,
        memberName: name,
        membershipTier: tier,
        designation: designation,
        companyName: company,
        avatarUrl: avatar,
        companyCategory: companyCategory,
      );
    }
  }

  /// Maps API `membership_status` to a user-friendly tier label.
  String _mapMembershipTier(String? status) {
    // Debug Override: Force Chartered visuals for testing
    if (_kDebugForceCharteredTier) return 'Charter Investor';

    if (status == null) return 'Unity Peer';

    final lowerStatus = status.toLowerCase().trim();

    // Specific API tags requested
    if (lowerStatus == 'only unity peer') return 'Only Unity Peer';
    if (lowerStatus == 'charter investor') return 'Charter Investor';

    // Backups / Mapping
    switch (lowerStatus) {
      case 'chartered_peer':
      case 'chartered':
        return 'Chartered Peer';
      case 'unity_peer':
        return 'Unity Peer';
      case 'free_peer':
      case 'free_trial_peer':
        return 'Free Peer';
      default:
        // Fallback: return the status text as is if not caught by free check
        return status;
    }
  }

  @override
  void dispose() {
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

  void changeTab(int index, {int? connectionsTab, bool? connectionsShowOnly}) {
    setState(() {
      _currentIndex = index;
      if (connectionsTab != null) if (connectionsShowOnly != null) {}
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
    setState(() {
      _currentIndex = index;
    });
    if (openConnections) {
      // Fire the notifier; MyPeersScreen is already alive in the IndexedStack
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
          return Scaffold(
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
            body: IndexedStack(
              index: _currentIndex == 2 ? 0 : _currentIndex,
              children: _screens,
            ),
            bottomNavigationBar: BottomNavBar(
              currentIndex: _currentIndex,
              onTap: _onTabTapped,
              requestsCount: homeState.connectionRequestsCount,
              alertsCount: homeState.meetingRequestsCount,
            ),
          );
        },
      ),
    );
  }
}
